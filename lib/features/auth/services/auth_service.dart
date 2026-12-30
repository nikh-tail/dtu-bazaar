import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/env_config.dart';
import '../../../core/errors/auth_failure.dart';
import '../models/user_profile.dart';

class AuthService {
  AuthService({SupabaseClient? supabaseClient})
      : _supabase = supabaseClient ?? Supabase.instance.client;

  final SupabaseClient _supabase;
  final GoogleSignIn _googleSignIn = GoogleSignIn.instance;
  bool _isGoogleInitialized = false;

  static const List<String> _scopes = ['email', 'profile'];

  Session? get currentSession => _supabase.auth.currentSession;
  User? get currentUser => _supabase.auth.currentUser;
  Stream<AuthState> get onAuthStateChange => _supabase.auth.onAuthStateChange;

  Future<void> _ensureGoogleInitialized() async {
    if (_isGoogleInitialized) return;

    EnvConfig.assertConfigured();
    await _googleSignIn.initialize(
      serverClientId: EnvConfig.googleWebClientId,
    );
    _isGoogleInitialized = true;
  }

  Future<AuthResponse> signInWithGoogle() async {
    try {
      await _ensureGoogleInitialized();

      if (!_googleSignIn.supportsAuthenticate()) {
        throw AuthFailure.configuration(
          'Native Google Sign-In is not supported on this device.',
        );
      }

      final GoogleSignInAccount googleUser = await _googleSignIn.authenticate();
      final String? idToken = googleUser.authentication.idToken;

      if (idToken == null || idToken.isEmpty) {
        throw const AuthFailure(
          type: AuthFailureType.unknown,
          message: 'Could not retrieve Google ID token. Please try again.',
        );
      }

      final authorization = await googleUser.authorizationClient
              .authorizationForScopes(_scopes) ??
          await googleUser.authorizationClient.authorizeScopes(_scopes);

      final String accessToken = authorization.accessToken;
      if (accessToken.isEmpty) {
        throw const AuthFailure(
          type: AuthFailureType.unknown,
          message: 'Could not retrieve Google access token. Please try again.',
        );
      }

      try {
        return await _supabase.auth.signInWithIdToken(
          provider: OAuthProvider.google,
          idToken: idToken,
          accessToken: accessToken,
        );
      } catch (e) {
        // Clear cached Google selection so the user can choose another account
        // if Supabase rejected this one (e.g. domain restriction hook).
        await _safeGoogleSignOut();
        rethrow;
      }
    } catch (e) {
      throw AuthFailure.fromException(e);
    }
  }

  Future<void> sendEmailOtp(String email) async {
    final normalizedEmail = email.trim().toLowerCase();
    try {
      await _supabase.auth.signInWithOtp(
        email: normalizedEmail,
      );
    } catch (e) {
      throw AuthFailure.fromException(e);
    }
  }

  Future<AuthResponse> verifyEmailOtp({
    required String email,
    required String token,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final normalizedToken = token.trim();
    try {
      return await _supabase.auth.verifyOTP(
        type: OtpType.email,
        email: normalizedEmail,
        token: normalizedToken,
      );
    } catch (e) {
      throw AuthFailure.fromException(e);
    }
  }

  Future<UserProfile?> fetchProfile(User user) async {
    try {
      final response = await _supabase
          .from('profiles')
          .select('id, email, name, avatar_url, created_at')
          .eq('id', user.id)
          .maybeSingle();

      if (response == null) {
        return UserProfile.fromAuthUser(user);
      }
      return UserProfile.fromJson(response);
    } catch (_) {
      // Fallback to auth metadata so an offline/slow profile query does not
      // break session restoration.
      return UserProfile.fromAuthUser(user);
    }
  }

  Future<void> signOut() async {
    try {
      await Future.wait([
        _supabase.auth.signOut(),
        _safeGoogleSignOut(),
      ]);
    } catch (e) {
      throw AuthFailure.fromException(e);
    }
  }

  Future<void> _safeGoogleSignOut() async {
    try {
      if (_isGoogleInitialized) {
        await _googleSignIn.signOut();
      }
    } catch (_) {
      // Ignore secondary Google sign-out errors so Supabase session always clears.
    }
  }
}
