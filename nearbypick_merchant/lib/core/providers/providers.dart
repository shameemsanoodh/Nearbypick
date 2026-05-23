import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/models.dart';
import '../services/firebase_service.dart';

// ─── Auth Provider ────────────────────────────────────────────────────────────
class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();

  User? get firebaseUser => _authService.currentUser;
  bool get isLoggedIn => firebaseUser != null;
  String? _verificationId;
  bool _isLoading = false;
  String? _error;

  bool get isLoading => _isLoading;
  String? get error => _error;

  void _setLoading(bool v) { _isLoading = v; notifyListeners(); }
  void _setError(String? v) { _error = v; notifyListeners(); }
  void clearError() { _error = null; notifyListeners(); }

  Stream<User?> get authStateChanges => _authService.authStateChanges;

  Future<bool> sendOtp(String phone) async {
    _setLoading(true);
    _setError(null);
    try {
      _verificationId = await _authService.sendOtp(phone);
      _setLoading(false);
      return true;
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
      return false;
    }
  }

  Future<UserCredential?> verifyOtp(String otp) async {
    if (_verificationId == null) {
      _setError('Please request OTP first');
      return null;
    }
    _setLoading(true);
    _setError(null);
    try {
      final cred = await _authService.verifyOtp(_verificationId!, otp);
      _setLoading(false);
      return cred;
    } on FirebaseAuthException catch (e) {
      _setError(_mapAuthError(e.code));
      _setLoading(false);
      return null;
    }
  }

  Future<void> signOut() async {
    await _authService.signOut();
    notifyListeners();
  }

  String _mapAuthError(String code) {
    switch (code) {
      case 'invalid-verification-code': return 'Wrong OTP. Please try again.';
      case 'session-expired':           return 'OTP expired. Request a new one.';
      case 'too-many-requests':         return 'Too many attempts. Please wait.';
      default:                           return 'Authentication failed. Try again.';
    }
  }
}

// ─── User Provider ────────────────────────────────────────────────────────────
class UserProvider extends ChangeNotifier {
  final FirestoreService _db = FirestoreService();

  AppUser? _user;
  bool _isLoading = false;
  String? _error;

  AppUser? get user => _user;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isOnboarded => _user?.isOnboardingComplete ?? false;

  void _setLoading(bool v) { _isLoading = v; notifyListeners(); }
  void _setError(String? v) { _error = v; notifyListeners(); }

  Future<void> loadUser(String userId) async {
    _setLoading(true);
    try {
      _user = await _db.getUser(userId);
      _setLoading(false);
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
    }
  }

  void listenToUser(String userId) {
    _db.userStream(userId).listen((u) {
      _user = u;
      notifyListeners();
    });
  }

  Future<void> createUser(AppUser user) async {
    await _db.createUser(user);
    _user = user;
    notifyListeners();
  }

  Future<void> updateUser(Map<String, dynamic> data) async {
    if (_user == null) return;
    await _db.updateUser(_user!.userId, data);
    _user = await _db.getUser(_user!.userId);
    notifyListeners();
  }

  void setUser(AppUser u) {
    _user = u;
    notifyListeners();
  }

  void clear() {
    _user = null;
    notifyListeners();
  }
}

// ─── Merchant Provider ────────────────────────────────────────────────────────
class MerchantProvider extends ChangeNotifier {
  final FirestoreService _db = FirestoreService();

  Merchant? _merchant;
  bool _isLoading = false;
  String? _error;

  Merchant? get merchant => _merchant;
  bool get isLoading => _isLoading;
  String? get error => _error;

  void _setLoading(bool v) { _isLoading = v; notifyListeners(); }

  Future<void> loadMerchant(String merchantId) async {
    _setLoading(true);
    _merchant = await _db.getMerchant(merchantId);
    _setLoading(false);
  }

  void listenToMerchant(String merchantId) {
    FirebaseFirestore.instance
        .collection('merchants')
        .doc(merchantId)
        .snapshots()
        .listen((doc) {
          if (doc.exists) {
            _merchant = Merchant.fromFirestore(doc);
            notifyListeners();
          }
        });
  }

  Future<void> toggleShopStatus() async {
    if (_merchant == null) return;
    final newStatus = !_merchant!.isOpen;
    await _db.updateMerchant(_merchant!.merchantId, {
      'isOpen': newStatus,
      'isManualOverride': true,
    });
    _merchant = _merchant!.copyWith(isOpen: newStatus, isManualOverride: true);
    notifyListeners();
  }

  Future<void> updateMerchant(Map<String, dynamic> data) async {
    if (_merchant == null) return;
    await _db.updateMerchant(_merchant!.merchantId, data);
    _merchant = await _db.getMerchant(_merchant!.merchantId);
    notifyListeners();
  }

  Future<String> createMerchant(Merchant merchant) async {
    final id = await _db.createMerchant(merchant);
    _merchant = merchant.copyWith();
    notifyListeners();
    return id;
  }

  void clear() {
    _merchant = null;
    notifyListeners();
  }
}

// ─── Shop List Provider ───────────────────────────────────────────────────────
class ShopListProvider extends ChangeNotifier {
  final FirestoreService _db = FirestoreService();

  List<Merchant> _shops = [];
  bool _isLoading = false;
  String? _selectedCategory;

  List<Merchant> get shops {
    if (_selectedCategory == null) return _shops;
    return _shops.where((s) => s.categories.contains(_selectedCategory)).toList();
  }
  bool get isLoading => _isLoading;
  String? get selectedCategory => _selectedCategory;

  void selectCategory(String? cat) {
    _selectedCategory = cat;
    notifyListeners();
  }

  void startListening({required double lat, required double lng, required double radiusKm}) {
    _isLoading = true;
    notifyListeners();

    _db.nearbyMerchantsStream(lat: lat, lng: lng, radiusKm: radiusKm).listen((shops) {
      _shops = shops;
      _isLoading = false;
      notifyListeners();
    });
  }
}

// ─── Broadcast Provider ───────────────────────────────────────────────────────
class BroadcastProvider extends ChangeNotifier {
  final FirestoreService _db = FirestoreService();

  Broadcast? _broadcast;
  List<BroadcastResponse> _responses = [];
  bool _isSearching = false;
  String? _error;

  Broadcast? get broadcast => _broadcast;
  List<BroadcastResponse> get responses => _responses;
  bool get isSearching => _isSearching;
  String? get error => _error;

  Future<void> createBroadcast(Broadcast broadcast) async {
    _isSearching = true;
    _error = null;
    notifyListeners();

    try {
      final id = await _db.createBroadcast(broadcast);

      // Listen to broadcast updates
      _db.broadcastStream(id).listen((b) {
        _broadcast = b;
        notifyListeners();
      });

      // Listen to responses
      _db.broadcastResponsesStream(id).listen((r) {
        _responses = r;
        notifyListeners();
      });

      _isSearching = false;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      _isSearching = false;
      notifyListeners();
    }
  }

  void clearBroadcast() {
    _broadcast = null;
    _responses = [];
    _isSearching = false;
    _error = null;
    notifyListeners();
  }
}

// ─── Notifications Provider ───────────────────────────────────────────────────
class NotificationsProvider extends ChangeNotifier {
  final FirestoreService _db = FirestoreService();

  List<AppNotification> _notifications = [];
  bool _isLoading = false;

  List<AppNotification> get notifications => _notifications;
  bool get isLoading => _isLoading;
  int get unreadCount => _notifications.where((n) => !n.isRead).length;

  void startListening(String userId) {
    _db.notificationsStream(userId).listen((notifs) {
      _notifications = notifs;
      notifyListeners();
    });
  }

  Future<void> markRead(String id) async {
    await _db.markNotificationRead(id);
  }

  Future<void> markAllRead(String userId) async {
    await _db.markAllNotificationsRead(userId);
  }
}


