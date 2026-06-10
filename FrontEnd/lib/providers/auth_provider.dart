import 'package:flutter/material.dart';
import '../services/api_service.dart';

class AuthProvider extends ChangeNotifier {
  bool _isLoggedIn = false;
  bool _isInitialized = false;  // Track whether auth check is complete
  Map<String, dynamic>? _user;
  bool _isLoading = false;
  String? _error;

  bool get isLoggedIn => _isLoggedIn;
  bool get isInitialized => _isInitialized;
  Map<String, dynamic>? get user => _user;
  bool get isLoading => _isLoading;
  String? get error => _error;

  // Initialize auth state
  Future<void> initializeAuth() async {
    _isLoggedIn = await ApiService.isLoggedIn();
    if (_isLoggedIn) {
      await fetchUserProfile();
    }
    _isInitialized = true;
    // Use microtask to avoid notifying during build phase
    Future.microtask(notifyListeners);
  }

  // Login with email and password
  Future<bool> loginWithEmail({
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    final result = await ApiService.loginWithEmail(
      email: email,
      password: password,
    );

    _isLoading = false;

    if (result['success']) {
      _isLoggedIn = true;
      _user = result['user'];
      _error = null;
      notifyListeners();
      return true;
    } else {
      _error = result['error'];
      notifyListeners();
      return false;
    }
  }

  // Request OTP
  Future<bool> requestOTP({required String phone}) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    final result = await ApiService.requestOTP(phone: phone);

    _isLoading = false;

    if (result['success']) {
      _error = null;
      notifyListeners();
      return true;
    } else {
      _error = result['error'];
      notifyListeners();
      return false;
    }
  }

  // Register with phone + OTP (new users)
  Future<bool> registerWithPhone({
    required String name,
    required String phone,
    required String otp,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    // First verify OTP to get token
    final result = await ApiService.loginWithOTP(phone: phone, otp: otp);

    _isLoading = false;

    if (result['success']) {
      _isLoggedIn = true;
      _user = result['user'];
      // Update name if it's empty (new user registered via OTP)
      if (_user != null && ((_user!['name'] as String?)?.isEmpty ?? true)) {
        await ApiService.updateUserName(name: name);
        _user!['name'] = name;
      }
      _error = null;
      _isInitialized = true;
      notifyListeners();
      return true;
    } else {
      _error = result['error'];
      notifyListeners();
      return false;
    }
  }

  // Login with OTP
  Future<bool> loginWithOTP({
    required String phone,
    required String otp,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    final result = await ApiService.loginWithOTP(
      phone: phone,
      otp: otp,
    );

    _isLoading = false;

    if (result['success']) {
      _isLoggedIn = true;
      _user = result['user'];
      _error = null;
      notifyListeners();
      return true;
    } else {
      _error = result['error'];
      notifyListeners();
      return false;
    }
  }

  // Register
  Future<bool> register({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    final result = await ApiService.register(
      name: name,
      email: email,
      phone: phone,
      password: password,
    );

    _isLoading = false;

    if (result['success']) {
      _isLoggedIn = true;
      _user = result['user'];
      _error = null;
      notifyListeners();
      return true;
    } else {
      _error = result['error'];
      notifyListeners();
      return false;
    }
  }

  // Fetch user profile
  Future<void> fetchUserProfile() async {
    final result = await ApiService.getUserProfile();
    if (result['success']) {
      _user = result['user'];
      _isLoggedIn = true;
    } else if (result['error'] == 'Unauthorized') {
      _isLoggedIn = false;
      _user = null;
    }
    // Don't notify here — caller (initializeAuth) will notify after setting _isInitialized
  }

  // Logout
  Future<void> logout() async {
    await ApiService.logout();
    _isLoggedIn = false;
    _user = null;
    _error = null;
    notifyListeners();
  }

  // Clear error
  void clearError() {
    _error = null;
    notifyListeners();
  }
}
