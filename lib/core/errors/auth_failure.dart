import 'dart:io';

import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

enum AuthFailureType {
  cancelled,
  noInternet,
  domainNotAllowed,
  configuration,
  unknown,
}

class AuthFailure implements Exception {
  const AuthFailure({
    required this.type,
    required this.message,
  });

  final AuthFailureType type;
  final String message;

  static AuthFailure cancelled() => const AuthFailure(
        type: AuthFailureType.cancelled,
        message: 'Sign-in was cancelled. Tap below whenever you are ready.',
      );

  static AuthFailure noInternet() => const AuthFailure(
        type: AuthFailureType.noInternet,
        message: 'No internet connection. Check your network and try again.',
      );

  static AuthFailure domainNotAllowed([String? serverMessage]) => AuthFailure(
        type: AuthFailureType.domainNotAllowed,
        message: serverMessage ??
            'This email domain is not allowed. Please sign in with your DTU email (@dtu.ac.in).',
      );

  static AuthFailure configuration(String message) => AuthFailure(
        type: AuthFailureType.configuration,
        message: message,
      );

  static AuthFailure fromException(Object error) {
    if (error is AuthFailure) {
      return error;
    }

    if (error is GoogleSignInException) {
      if (error.code == GoogleSignInExceptionCode.canceled) {
        return AuthFailure.cancelled();
      }
      final description = (error.description ?? '').toLowerCase();
      if (_looksLikeNetworkError(description)) {
        return AuthFailure.noInternet();
      }
      return const AuthFailure(
        type: AuthFailureType.unknown,
        message: 'Google Sign-In failed. Please try again.',
      );
    }

    if (error is SocketException) {
      return AuthFailure.noInternet();
    }

    if (error is AuthException) {
      final msg = error.message.toLowerCase();
      final status = error.statusCode;
      if (_looksLikeDomainRestriction(msg, status)) {
        return AuthFailure.domainNotAllowed(error.message);
      }
      if (_looksLikeNetworkError(msg)) {
        return AuthFailure.noInternet();
      }
      return AuthFailure(
        type: AuthFailureType.unknown,
        message: error.message.isNotEmpty
            ? error.message
            : 'Authentication failed. Please try again.',
      );
    }

    final raw = error.toString().toLowerCase();
    if (_looksLikeNetworkError(raw)) {
      return AuthFailure.noInternet();
    }
    if (_looksLikeDomainRestriction(raw, null)) {
      return AuthFailure.domainNotAllowed();
    }

    return const AuthFailure(
      type: AuthFailureType.unknown,
      message: 'Something went wrong while signing in. Please try again.',
    );
  }

  static bool _looksLikeNetworkError(String text) {
    return text.contains('socketexception') ||
        text.contains('failed host lookup') ||
        text.contains('network is unreachable') ||
        text.contains('connection refused') ||
        text.contains('connection reset') ||
        text.contains('clientexception') ||
        text.contains('timed out') ||
        text.contains('no internet');
  }

  static bool _looksLikeDomainRestriction(String text, String? statusCode) {
    if (statusCode == '403') return true;
    return text.contains('domain not allowed') ||
        text.contains('dtu email') ||
        text.contains('not allowed to sign up') ||
        text.contains('email domain') ||
        text.contains('allowed_domains');
  }

  @override
  String toString() => 'AuthFailure($type): $message';
}
