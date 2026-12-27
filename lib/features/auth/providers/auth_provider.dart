import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/auth_failure.dart';
import '../models/user_profile.dart';
import '../services/auth_service.dart';

enum AuthStatus {
  initializing,
  unauthenticated,
  authenticated,
}

class AuthProvider extends ChangeNotifier {
  AuthProvider({required AuthService authService}) : _authService = authService {
    _authSubscription = _authService.onAuthStateChange.listen(_handleAuthEvent);
    _bootstrap();
  }

  final AuthService _authService;
  StreamSubscription<AuthState>? _authSubscription;

  AuthStatus _status = AuthStatus.initializing;
  UserProfile? _profile;
  bool _isLoading = false;
  String? _errorMessage;

  AuthStatus get status => _status;
  UserProfile? get profile => _profile;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> _bootstrap() async {
    final user = _authService.currentUser;
    if (user == null) {
      _status = AuthStatus.unauthenticated;
      notifyListeners();
      return;
    }

    _profile = await _authService.fetchProfile(user);
    _status = AuthStatus.authenticated;
    notifyListeners();
  }

  Future<void> _handleAuthEvent(AuthState data) async {
    final event = data.event;
    final user = data.session?.user;

    if (event == AuthChangeEvent.signedOut || user == null) {
      _profile = null;
      _status = AuthStatus.unauthenticated;
      notifyListeners();
      return;
    }

    if (event == AuthChangeEvent.signedIn ||
        event == AuthChangeEvent.tokenRefreshed ||
        event == AuthChangeEvent.userUpdated) {
      _profile = await _authService.fetchProfile(user);
      _status = AuthStatus.authenticated;
      _errorMessage = null;
      notifyListeners();
    }
  }

  Future<void> signInWithGoogle() async {
    if (_isLoading) return;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _authService.signInWithGoogle();
      final user = response.user ?? _authService.currentUser;
      if (user != null) {
        _profile = await _authService.fetchProfile(user);
        _status = AuthStatus.authenticated;
      }
    } on AuthFailure catch (failure) {
      _errorMessage = failure.message;
    } catch (error) {
      _errorMessage = AuthFailure.fromException(error).message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    if (_isLoading) return;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _authService.signOut();
      _profile = null;
      _status = AuthStatus.unauthenticated;
    } on AuthFailure catch (failure) {
      _errorMessage = failure.message;
    } catch (error) {
      _errorMessage = AuthFailure.fromException(error).message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }
}
