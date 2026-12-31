import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/auth_failure.dart';
import '../data/hostels.dart';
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
  Timer? _resendTimer;

  static const int _resendCooldownDuration = 60;

  // Quick client-side feedback only; server hook is the source of truth.
  static const Set<String> _exactAllowedDomains = {
    'dtu.ac.in',
    'delhitechnologicaluniversity.edu',
    'gmail.com',
  };

  static const Set<String> _subdomainAllowedDomains = {
    'dtu.ac.in',
    'delhitechnologicaluniversity.edu',
  };

  static final RegExp _emailRegex = RegExp(
    r'^[a-z0-9._%+\-]+@[a-z0-9.\-]+\.[a-z]{2,}$',
  );

  AuthStatus _status = AuthStatus.initializing;
  UserProfile? _profile;
  bool _profileLoadFailed = false;
  bool _isRetryingProfile = false;
  bool _isSavingProfile = false;
  bool _isGoogleLoading = false;
  bool _isSendingOtp = false;
  bool _isVerifyingOtp = false;
  bool _isSigningOut = false;
  String? _pendingOtpEmail;
  int _resendSecondsRemaining = 0;
  String? _errorMessage;

  AuthStatus get status => _status;
  UserProfile? get profile => _profile;
  bool get profileLoadFailed => _profileLoadFailed;
  bool get isRetryingProfile => _isRetryingProfile;
  bool get isSavingProfile => _isSavingProfile;
  bool get isGoogleLoading => _isGoogleLoading;
  bool get isSendingOtp => _isSendingOtp;
  bool get isVerifyingOtp => _isVerifyingOtp;
  bool get isSigningOut => _isSigningOut;
  bool get isLoading =>
      _isGoogleLoading ||
      _isSendingOtp ||
      _isVerifyingOtp ||
      _isSigningOut ||
      _isSavingProfile ||
      _isRetryingProfile;
  String? get pendingOtpEmail => _pendingOtpEmail;
  int get resendSecondsRemaining => _resendSecondsRemaining;
  bool get canResendOtp => _resendSecondsRemaining == 0 && !isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> _bootstrap() async {
    final user = _authService.currentUser;
    if (user == null) {
      _status = AuthStatus.unauthenticated;
      notifyListeners();
      return;
    }

    await _loadProfileForUser(user);
    _status = AuthStatus.authenticated;
    notifyListeners();
  }

  Future<void> _loadProfileForUser(User user) async {
    try {
      _profile = await _authService.fetchProfileStrict(user);
      _profileLoadFailed = false;
    } catch (_) {
      // Never assume the profile is incomplete when offline/failing to load.
      _profile = null;
      _profileLoadFailed = true;
    }
  }

  Future<void> retryLoadProfile() async {
    final user = _authService.currentUser;
    if (user == null || _isRetryingProfile) return;

    _isRetryingProfile = true;
    _errorMessage = null;
    notifyListeners();

    await _loadProfileForUser(user);
    if (_profileLoadFailed) {
      _errorMessage =
          'Could not load your profile. Check your internet and try again.';
    }

    _isRetryingProfile = false;
    notifyListeners();
  }

  Future<void> _handleAuthEvent(AuthState data) async {
    final event = data.event;
    final user = data.session?.user;

    if (event == AuthChangeEvent.signedOut || user == null) {
      _profile = null;
      _profileLoadFailed = false;
      _status = AuthStatus.unauthenticated;
      notifyListeners();
      return;
    }

    if (event == AuthChangeEvent.signedIn ||
        event == AuthChangeEvent.tokenRefreshed ||
        event == AuthChangeEvent.userUpdated) {
      _stopResendTimer();
      _pendingOtpEmail = null;
      await _loadProfileForUser(user);
      _status = AuthStatus.authenticated;
      _errorMessage = null;
      notifyListeners();
    }
  }

  Future<void> signInWithGoogle() async {
    if (isLoading) return;

    _isGoogleLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _authService.signInWithGoogle();
      final user = response.user ?? _authService.currentUser;
      if (user != null) {
        _stopResendTimer();
        _pendingOtpEmail = null;
        await _loadProfileForUser(user);
        _status = AuthStatus.authenticated;
      }
    } on AuthFailure catch (failure) {
      _errorMessage = failure.message;
    } catch (error) {
      _errorMessage = AuthFailure.fromException(error).message;
    } finally {
      _isGoogleLoading = false;
      notifyListeners();
    }
  }

  Future<bool> sendEmailOtp(String rawEmail) async {
    if (isLoading) return false;

    final normalizedEmail = rawEmail.trim().toLowerCase();
    final validationError = _validateEmail(normalizedEmail);
    if (validationError != null) {
      _errorMessage = validationError.message;
      notifyListeners();
      return false;
    }

    _isSendingOtp = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _authService.sendEmailOtp(normalizedEmail);
      _pendingOtpEmail = normalizedEmail;
      _startResendTimer();
      return true;
    } on AuthFailure catch (failure) {
      _errorMessage = failure.message;
      return false;
    } catch (error) {
      _errorMessage = AuthFailure.fromException(error).message;
      return false;
    } finally {
      _isSendingOtp = false;
      notifyListeners();
    }
  }

  Future<bool> resendEmailOtp() async {
    final email = _pendingOtpEmail;
    if (email == null || !canResendOtp) return false;
    return sendEmailOtp(email);
  }

  Future<bool> verifyEmailOtp(String rawCode) async {
    if (isLoading) return false;

    final email = _pendingOtpEmail;
    if (email == null) return false;

    final digitsOnly = rawCode.replaceAll(RegExp(r'\D'), '');
    if (digitsOnly.length != 6) {
      _errorMessage = 'Please enter the 6-digit verification code.';
      notifyListeners();
      return false;
    }

    _isVerifyingOtp = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _authService.verifyEmailOtp(
        email: email,
        token: digitsOnly,
      );
      final user = response.user ?? _authService.currentUser;
      if (user != null) {
        _stopResendTimer();
        _pendingOtpEmail = null;
        await _loadProfileForUser(user);
        _status = AuthStatus.authenticated;
        return true;
      }
      _errorMessage = AuthFailure.invalidOrExpiredOtp().message;
      return false;
    } on AuthFailure catch (failure) {
      _errorMessage = failure.message;
      return false;
    } catch (error) {
      _errorMessage = AuthFailure.fromException(error).message;
      return false;
    } finally {
      _isVerifyingOtp = false;
      notifyListeners();
    }
  }

  Future<bool> saveQuickDetails({
    required String firstName,
    required String gender,
    required String residenceType,
    required String? hostel,
  }) async {
    final user = _authService.currentUser;
    if (user == null || isLoading) return false;

    final trimmedFirst = firstName.trim();
    if (trimmedFirst.length < 2 || trimmedFirst.length > 30) {
      _errorMessage = 'First name must be between 2 and 30 characters.';
      notifyListeners();
      return false;
    }
    if (gender != 'male' && gender != 'female') {
      _errorMessage = 'Please select your gender.';
      notifyListeners();
      return false;
    }
    if (residenceType != 'day_scholar' && residenceType != 'hosteller') {
      _errorMessage = 'Please tell us where you stay.';
      notifyListeners();
      return false;
    }
    if (residenceType == 'hosteller' &&
        !DtuHostels.isValidForGender(gender: gender, hostel: hostel)) {
      _errorMessage = 'Please select your hostel.';
      notifyListeners();
      return false;
    }

    _isSavingProfile = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _profile = await _authService.saveQuickDetails(
        userId: user.id,
        firstName: trimmedFirst,
        gender: gender,
        residenceType: residenceType,
        hostel: residenceType == 'hosteller' ? hostel : null,
      );
      _profileLoadFailed = false;
      return true;
    } catch (_) {
      _errorMessage =
          "We couldn't save your details. Check your internet and try again.";
      return false;
    } finally {
      _isSavingProfile = false;
      notifyListeners();
    }
  }

  void clearPendingOtp() {
    _stopResendTimer();
    _pendingOtpEmail = null;
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> signOut() async {
    if (isLoading) return;

    _isSigningOut = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _authService.signOut();
      _stopResendTimer();
      _pendingOtpEmail = null;
      _profile = null;
      _profileLoadFailed = false;
      _status = AuthStatus.unauthenticated;
    } on AuthFailure catch (failure) {
      _errorMessage = failure.message;
    } catch (error) {
      _errorMessage = AuthFailure.fromException(error).message;
    } finally {
      _isSigningOut = false;
      notifyListeners();
    }
  }

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  AuthFailure? _validateEmail(String email) {
    if (email.isEmpty || !_emailRegex.hasMatch(email)) {
      return AuthFailure.invalidEmail();
    }
    if (email.contains('+')) {
      return AuthFailure.aliasNotAllowed();
    }
    final domain = email.split('@').last;
    final isAllowed = _exactAllowedDomains.contains(domain) ||
        _subdomainAllowedDomains.any((allowed) => domain.endsWith('.$allowed'));
    if (!isAllowed) {
      return AuthFailure.domainNotAllowed();
    }
    return null;
  }

  void _startResendTimer() {
    _resendTimer?.cancel();
    _resendSecondsRemaining = _resendCooldownDuration;
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_resendSecondsRemaining <= 1) {
        _resendSecondsRemaining = 0;
        timer.cancel();
      } else {
        _resendSecondsRemaining--;
      }
      notifyListeners();
    });
  }

  void _stopResendTimer() {
    _resendTimer?.cancel();
    _resendTimer = null;
    _resendSecondsRemaining = 0;
  }

  @override
  void dispose() {
    _stopResendTimer();
    _authSubscription?.cancel();
    super.dispose();
  }
}
