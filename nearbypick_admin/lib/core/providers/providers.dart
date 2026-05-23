import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/models.dart';
import '../services/firebase_service.dart';

// ─── Admin Auth Provider ──────────────────────────────────────────────────────
class AdminAuthProvider extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  User? get firebaseUser => _auth.currentUser;
  bool get isLoggedIn => firebaseUser != null;
  bool _isLoading = false;
  String? _error;

  bool get isLoading => _isLoading;
  String? get error => _error;

  void _setLoading(bool v) { _isLoading = v; notifyListeners(); }
  void _setError(String? v) { _error = v; notifyListeners(); }
  void clearError() { _error = null; notifyListeners(); }

  /// Admin logs in with email + password (not OTP)
  Future<bool> signInWithEmail(String email, String password) async {
    _setLoading(true);
    _setError(null);
    try {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
      _setLoading(false);
      return true;
    } on FirebaseAuthException catch (e) {
      _setError(_mapError(e.code));
      _setLoading(false);
      return false;
    }
  }

  Future<void> signOut() async {
    await _auth.signOut();
    notifyListeners();
  }

  String _mapError(String code) {
    switch (code) {
      case 'user-not-found':    return 'No admin account found with this email.';
      case 'wrong-password':    return 'Incorrect password.';
      case 'invalid-email':     return 'Invalid email address.';
      case 'too-many-requests': return 'Too many attempts. Please wait.';
      default:                   return 'Authentication failed. Try again.';
    }
  }
}

// ─── Admin Stats Provider ─────────────────────────────────────────────────────
class AdminStatsProvider extends ChangeNotifier {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  int _totalUsers = 0;
  int _totalMerchants = 0;
  int _totalBroadcasts = 0;
  int _totalReservations = 0;
  int _activeBroadcasts = 0;
  int _pendingVerification = 0;
  double _totalRevenue = 0;
  bool _isLoading = false;
  String? _error;

  int get totalUsers => _totalUsers;
  int get totalMerchants => _totalMerchants;
  int get totalBroadcasts => _totalBroadcasts;
  int get totalReservations => _totalReservations;
  int get activeBroadcasts => _activeBroadcasts;
  int get pendingVerification => _pendingVerification;
  double get totalRevenue => _totalRevenue;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> loadStats() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final results = await Future.wait([
        _db.collection('users').get(),
        _db.collection('merchants').get(),
        _db.collection('broadcasts').get(),
        _db.collection('reservations').get(),
        _db.collection('broadcasts').where('status', isEqualTo: 'active').get(),
        _db.collection('merchants').where('isVerified', isEqualTo: false).get(),
      ]);

      _totalUsers = results[0].size;
      _totalMerchants = results[1].size;
      _totalBroadcasts = results[2].size;
      _totalReservations = results[3].size;
      _activeBroadcasts = results[4].size;
      _pendingVerification = results[5].size;

      // Calculate revenue
      double rev = 0;
      for (final doc in results[3].docs) {
        final data = doc.data() as Map<String, dynamic>;
        if (data['status'] == 'completed') {
          rev += (data['amount'] as num?)?.toDouble() ?? 0;
        }
      }
      _totalRevenue = rev;

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }
}

// ─── Admin Users Provider ─────────────────────────────────────────────────────
class AdminUsersProvider extends ChangeNotifier {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  List<AppUser> _users = [];
  bool _isLoading = false;
  String? _error;
  String _searchQuery = '';

  List<AppUser> get users => _searchQuery.isEmpty
      ? _users
      : _users.where((u) =>
          u.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          u.phone.contains(_searchQuery)).toList();
  bool get isLoading => _isLoading;
  String? get error => _error;

  void setSearch(String q) {
    _searchQuery = q;
    notifyListeners();
  }

  Future<void> loadUsers() async {
    _isLoading = true;
    notifyListeners();
    try {
      final snap = await _db.collection('users').get();
      _users = snap.docs.map((d) => AppUser.fromFirestore(d)).toList();
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> toggleUserActive(String userId, bool isActive) async {
    try {
      await _db.collection('users').doc(userId).update({'isActive': isActive});
      final idx = _users.indexWhere((u) => u.userId == userId);
      if (idx != -1) {
        _users[idx] = _users[idx].copyWith(isActive: isActive);
        notifyListeners();
      }
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }
}

// ─── Admin Merchants Provider ─────────────────────────────────────────────────
class AdminMerchantsProvider extends ChangeNotifier {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  List<Merchant> _merchants = [];
  bool _isLoading = false;
  String? _error;
  String _searchQuery = '';
  bool _showUnverifiedOnly = false;

  List<Merchant> get merchants {
    var list = _merchants;
    if (_showUnverifiedOnly) list = list.where((m) => !m.isVerified).toList();
    if (_searchQuery.isNotEmpty) {
      list = list.where((m) =>
          m.shopName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          m.city.toLowerCase().contains(_searchQuery.toLowerCase())).toList();
    }
    return list;
  }
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get showUnverifiedOnly => _showUnverifiedOnly;

  void setSearch(String q) { _searchQuery = q; notifyListeners(); }
  void toggleUnverifiedFilter() { _showUnverifiedOnly = !_showUnverifiedOnly; notifyListeners(); }

  Future<void> loadMerchants() async {
    _isLoading = true;
    notifyListeners();
    try {
      final snap = await _db.collection('merchants').get();
      _merchants = snap.docs.map((d) => Merchant.fromFirestore(d)).toList();
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> verifyMerchant(String merchantId) async {
    try {
      await _db.collection('merchants').doc(merchantId).update({'isVerified': true});
      final idx = _merchants.indexWhere((m) => m.merchantId == merchantId);
      if (idx != -1) {
        _merchants[idx] = _merchants[idx].copyWith(isVerified: true);
        notifyListeners();
      }
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  Future<void> toggleMerchantActive(String merchantId, bool isOpen) async {
    try {
      await _db.collection('merchants').doc(merchantId).update({'isOpen': isOpen});
      final idx = _merchants.indexWhere((m) => m.merchantId == merchantId);
      if (idx != -1) {
        _merchants[idx] = _merchants[idx].copyWith(isOpen: isOpen);
        notifyListeners();
      }
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }
}
