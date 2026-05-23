import 'dart:async';
import 'dart:typed_data';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import '../models/models.dart';
import '../utils/geo_utils.dart';

// ─── Auth Service ─────────────────────────────────────────────────────────────
class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  User? get currentUser => _auth.currentUser;
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// Send OTP to phone number
  Future<String> sendOtp(String phoneNumber) async {
    String verificationId = '';
    final completer = Completer<String>();
    await _auth.verifyPhoneNumber(
      phoneNumber: phoneNumber,
      timeout: const Duration(seconds: 60),
      verificationCompleted: (PhoneAuthCredential credential) async {
        // Auto-verify on Android
        await _auth.signInWithCredential(credential);
      },
      verificationFailed: (FirebaseAuthException e) {
        completer.completeError(e.message ?? 'Verification failed');
      },
      codeSent: (String vid, int? resendToken) {
        verificationId = vid;
        completer.complete(vid);
      },
      codeAutoRetrievalTimeout: (String vid) {
        if (!completer.isCompleted) completer.complete(vid);
      },
    );
    return completer.future;
  }

  /// Verify OTP and sign in
  Future<UserCredential> verifyOtp(String verificationId, String smsCode) async {
    final credential = PhoneAuthProvider.credential(
      verificationId: verificationId,
      smsCode: smsCode,
    );
    return _auth.signInWithCredential(credential);
  }

  Future<void> signOut() => _auth.signOut();
}

// ─── Firestore Service ────────────────────────────────────────────────────────
class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ── Users ──────────────────────────────────────────────────────────────────
  Future<AppUser?> getUser(String userId) async {
    final doc = await _db.collection('users').doc(userId).get();
    if (!doc.exists) return null;
    return AppUser.fromFirestore(doc);
  }

  Future<void> createUser(AppUser user) =>
      _db.collection('users').doc(user.userId).set(user.toMap());

  Future<void> updateUser(String userId, Map<String, dynamic> data) =>
      _db.collection('users').doc(userId).update({
        ...data,
        'updatedAt': FieldValue.serverTimestamp(),
      });

  Stream<AppUser?> userStream(String userId) =>
      _db.collection('users').doc(userId).snapshots().map(
        (doc) => doc.exists ? AppUser.fromFirestore(doc) : null,
      );

  // ── Merchants ──────────────────────────────────────────────────────────────
  Future<Merchant?> getMerchant(String merchantId) async {
    final doc = await _db.collection('merchants').doc(merchantId).get();
    if (!doc.exists) return null;
    return Merchant.fromFirestore(doc);
  }

  Future<String> createMerchant(Merchant merchant) async {
    final ref = _db.collection('merchants').doc();
    await ref.set(merchant.copyWith().toMap());
    return ref.id;
  }

  Future<void> updateMerchant(String merchantId, Map<String, dynamic> data) =>
      _db.collection('merchants').doc(merchantId).update(data);

  /// Fetch verified merchants near a location using geohash prefix
  Future<List<Merchant>> getNearbyMerchants({
    required double lat,
    required double lng,
    required double radiusKm,
    String? categoryFilter,
  }) async {
    final center = GeoUtils.encode(lat, lng, precision: 6);
    final prefixes = GeoUtils.neighborPrefixes(center.substring(0, 5));

    List<Merchant> results = [];

    for (final prefix in prefixes) {
      Query q = _db
          .collection('merchants')
          .where('isVerified', isEqualTo: true)
          .where('geohash', isGreaterThanOrEqualTo: prefix)
          .where('geohash', isLessThan: '${prefix}z');

      if (categoryFilter != null) {
        q = q.where('categories', arrayContains: categoryFilter);
      }

      final snap = await q.get();
      for (final doc in snap.docs) {
        final m = Merchant.fromFirestore(doc);
        if (m.location != null) {
          final dist = GeoUtils.distanceKm(lat, lng, m.location!.latitude, m.location!.longitude);
          if (dist <= radiusKm) results.add(m);
        }
      }
    }

    // Remove duplicates & sort by distance
    final seen = <String>{};
    results = results.where((m) => seen.add(m.merchantId)).toList();
    return results;
  }

  Stream<List<Merchant>> nearbyMerchantsStream({
    required double lat,
    required double lng,
    required double radiusKm,
  }) {
    // Stream of all verified merchants (client-side distance filter)
    return _db
        .collection('merchants')
        .where('isVerified', isEqualTo: true)
        .snapshots()
        .map((snap) {
          return snap.docs
              .map((d) => Merchant.fromFirestore(d))
              .where((m) {
                if (m.location == null) return false;
                return GeoUtils.distanceKm(lat, lng, m.location!.latitude, m.location!.longitude) <= radiusKm;
              })
              .toList()
            ..sort((a, b) {
              final da = GeoUtils.distanceKm(lat, lng, a.location!.latitude, a.location!.longitude);
              final db_ = GeoUtils.distanceKm(lat, lng, b.location!.latitude, b.location!.longitude);
              return da.compareTo(db_);
            });
        });
  }

  // ── Broadcasts ─────────────────────────────────────────────────────────────
  Future<String> createBroadcast(Broadcast broadcast) async {
    final ref = _db.collection('broadcasts').doc();
    await ref.set(broadcast.toMap());
    return ref.id;
  }

  Stream<Broadcast?> broadcastStream(String broadcastId) =>
      _db.collection('broadcasts').doc(broadcastId).snapshots().map(
        (doc) => doc.exists ? Broadcast.fromFirestore(doc) : null,
      );

  // ── Broadcast Responses ────────────────────────────────────────────────────
  Stream<List<BroadcastResponse>> broadcastResponsesStream(String broadcastId) =>
      _db
          .collection('broadcastResponses')
          .where('broadcastId', isEqualTo: broadcastId)
          .snapshots()
          .map((s) => s.docs.map((d) => BroadcastResponse.fromFirestore(d)).toList());

  Future<void> createBroadcastResponse(BroadcastResponse response) =>
      _db.collection('broadcastResponses').doc().set(response.toMap());

  // ── Reservations ───────────────────────────────────────────────────────────
  Future<String> createReservation(Reservation reservation) async {
    final ref = _db.collection('reservations').doc();
    await ref.set(reservation.toMap());
    return ref.id;
  }

  Future<void> updateReservationStatus(String reservationId, ReservationStatus status) =>
      _db.collection('reservations').doc(reservationId).update({
        'status': status.firestoreValue,
        'updatedAt': FieldValue.serverTimestamp(),
      });

  Stream<List<Reservation>> userReservationsStream(String userId) =>
      _db
          .collection('reservations')
          .where('userId', isEqualTo: userId)
          .snapshots()
          .map((s) {
            final list = s.docs.map((d) => Reservation.fromFirestore(d)).toList();
            list.sort((a, b) => (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)));
            return list;
          });

  Stream<List<Reservation>> merchantReservationsStream(String merchantId) =>
      _db
          .collection('reservations')
          .where('merchantId', isEqualTo: merchantId)
          .snapshots()
          .map((s) {
            final list = s.docs.map((d) => Reservation.fromFirestore(d)).toList();
            list.sort((a, b) => (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)));
            return list;
          });

  // ── Offers ─────────────────────────────────────────────────────────────────
  Future<String> createOffer(MerchantOffer offer) async {
    final ref = _db.collection('merchantOffers').doc();
    await ref.set(offer.toMap());
    return ref.id;
  }

  Stream<List<MerchantOffer>> userOffersStream(String userId) =>
      _db
          .collection('merchantOffers')
          .where('targetedUserIds', arrayContains: userId)
          .snapshots()
          .map((s) => s.docs.map((d) => MerchantOffer.fromFirestore(d)).toList());

  Stream<List<MerchantOffer>> merchantOffersStream(String merchantId) =>
      _db
          .collection('merchantOffers')
          .where('merchantId', isEqualTo: merchantId)
          .snapshots()
          .map((s) => s.docs.map((d) => MerchantOffer.fromFirestore(d)).toList());

  // ── Notifications ──────────────────────────────────────────────────────────
  Stream<List<AppNotification>> notificationsStream(String userId) =>
      _db
          .collection('notifications')
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .limit(50)
          .snapshots()
          .map((s) => s.docs.map((d) => AppNotification.fromFirestore(d)).toList());

  Future<void> markNotificationRead(String notificationId) =>
      _db.collection('notifications').doc(notificationId).update({'isRead': true});

  Future<void> markAllNotificationsRead(String userId) async {
    final snap = await _db
        .collection('notifications')
        .where('userId', isEqualTo: userId)
        .where('isRead', isEqualTo: false)
        .get();
    final batch = _db.batch();
    for (final doc in snap.docs) {
      batch.update(doc.reference, {'isRead': true});
    }
    await batch.commit();
  }

  // ── Merchant broadcast stream (merchant side) ──────────────────────────────
  Stream<List<Broadcast>> merchantBroadcastsStream(String merchantId) =>
      _db
          .collection('broadcasts')
          .where('notifiedMerchants', arrayContains: merchantId)
          .where('status', isEqualTo: 'active')
          .snapshots()
          .map((s) => s.docs.map((d) => Broadcast.fromFirestore(d)).toList());

  // ── Admin methods ──────────────────────────────────────────────────────────
  Stream<List<AppUser>> allUsersStream() =>
      _db.collection('users').orderBy('createdAt', descending: true)
          .snapshots()
          .map((s) => s.docs.map((d) => AppUser.fromFirestore(d)).toList());

  Stream<List<Merchant>> allMerchantsStream() =>
      _db.collection('merchants').orderBy('createdAt', descending: true)
          .snapshots()
          .map((s) => s.docs.map((d) => Merchant.fromFirestore(d)).toList());

  Stream<List<Broadcast>> allBroadcastsStream() =>
      _db.collection('broadcasts').orderBy('createdAt', descending: true)
          .limit(100)
          .snapshots()
          .map((s) => s.docs.map((d) => Broadcast.fromFirestore(d)).toList());

  Future<void> verifyMerchant(String merchantId, bool verified) =>
      _db.collection('merchants').doc(merchantId).update({'isVerified': verified});

  Future<void> banUser(String userId, bool banned) =>
      _db.collection('users').doc(userId).update({'isActive': !banned});

  Future<Map<String, dynamic>> getAdminConfig() async {
    final doc = await _db.collection('admin').doc('config').get();
    return doc.data() ?? {};
  }

  Future<void> updateAdminConfig(Map<String, dynamic> data) =>
      _db.collection('admin').doc('config').set(data, SetOptions(merge: true));
}

// ─── Storage Service ──────────────────────────────────────────────────────────
class StorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;

  /// Upload raw bytes (works on both web and mobile)
  Future<String> uploadFileBytes({
    required Uint8List fileBytes,
    required String path,
    String? contentType,
    void Function(double)? onProgress,
  }) async {
    final ref = _storage.ref(path);
    final metadata = contentType != null
        ? SettableMetadata(contentType: contentType)
        : null;
    final task = ref.putData(fileBytes, metadata);

    if (onProgress != null) {
      task.snapshotEvents.listen((snap) {
        final progress = snap.bytesTransferred / snap.totalBytes;
        onProgress(progress);
      });
    }

    await task;
    return ref.getDownloadURL();
  }

  Future<String> uploadBytes({
    required Uint8List bytes,
    required String path,
  }) async {
    final ref = _storage.ref(path);
    await ref.putData(bytes);
    return ref.getDownloadURL();
  }

  Future<void> deleteFile(String url) async {
    try {
      await _storage.refFromURL(url).delete();
    } catch (_) {}
  }
}

// ─── FCM Service ──────────────────────────────────────────────────────────────
class FcmService {
  final FirebaseMessaging _fcm = FirebaseMessaging.instance;

  Future<String?> getToken() => _fcm.getToken();

  Future<void> requestPermission() async {
    await _fcm.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
  }

  Future<void> subscribeToTopic(String topic) => _fcm.subscribeToTopic(topic);
  Future<void> unsubscribeFromTopic(String topic) => _fcm.unsubscribeFromTopic(topic);

  Stream<RemoteMessage> get onMessage => FirebaseMessaging.onMessage;
  Stream<RemoteMessage> get onMessageOpenedApp => FirebaseMessaging.onMessageOpenedApp;
}


