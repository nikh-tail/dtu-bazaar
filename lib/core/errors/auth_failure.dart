import 'dart:io';

import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

enum AuthFailureType {
  cancelled,
  noInternet,
  invalidEmail,
  domainNotAllowed,
  invalidOrExpiredOtp,
  rateLimited,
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

  static AuthFailure invalidEmail() => const AuthFailure(
        type: AuthFailureType.invalidEmail,
        message: 'Please enter a valid email address.',
      );

  static AuthFailure aliasNotAllowed() => const AuthFailure(
        type: AuthFailureType.domainNotAllowed,
        message:
            'Email aliases with "+" are not allowed. Use your main DTU email or Gmail.',
      );

  static AuthFailure domainNotAllowed() => const AuthFailure(
        type: AuthFailureType.domainNotAllowed,
        message:
            'Only DTU email (@dtu.ac.in, @delhitechnologicaluniversity.edu) or Gmail (@gmail.com) is accepted.',
      );

  static AuthFailure emailSendFailed() => const AuthFailure(
        type: AuthFailureType.unknown,
        message: "We couldn't send the code. Try again or use Google.",
      );

  static AuthFailure invalidOrExpiredOtp() => const AuthFailure(
        type: AuthFailureType.invalidOrExpiredOtp,
        message:
            'Invalid or expired code. Please check the 6-digit code or resend a new one.',
      );

  static AuthFailure rateLimited() => const AuthFailure(
        type: AuthFailureType.rateLimited,
        message: 'Too many requests. Please wait a minute before trying again.',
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

      if (_looksLikeEmailSendFailure(msg)) {
        return AuthFailure.emailSendFailed();
      }
      if (_looksLikeRateLimit(msg, status)) {
        return AuthFailure.rateLimited();
      }
      if (_looksLikeInvalidOtp(msg)) {
        return AuthFailure.invalidOrExpiredOtp();
      }
      if (_looksLikeAliasRestriction(msg)) {
        return AuthFailure.aliasNotAllowed();
      }
      if (_looksLikeDomainRestriction(msg, status)) {
        return AuthFailure.domainNotAllowed();
      }
      if (_looksLikeInvalidEmail(msg)) {
        return AuthFailure.invalidEmail();
      }
      if (_looksLikeNetworkError(msg)) {
        return AuthFailure.noInternet();
      }
      return const AuthFailure(
        type: AuthFailureType.unknown,
        message: 'Authentication failed. Please try again.',
      );
    }

    final raw = error.toString().toLowerCase();
    if (_looksLikeNetworkError(raw)) {
      return AuthFailure.noInternet();
    }
    if (_looksLikeEmailSendFailure(raw)) {
      return AuthFailure.emailSendFailed();
    }
    if (_looksLikeRateLimit(raw, null)) {
      return AuthFailure.rateLimited();
    }
    if (_looksLikeInvalidOtp(raw)) {
      return AuthFailure.invalidOrExpiredOtp();
    }
    if (_looksLikeAliasRestriction(raw)) {
      return AuthFailure.aliasNotAllowed();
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

  static bool _looksLikeEmailSendFailure(String text) {
    return text.contains('error sending confirmation email') ||
        text.contains('error sending magic link email') ||
        text.contains('error sending recovery email') ||
        text.contains('error sending email') ||
        text.contains('smtp');
  }

  static bool _looksLikeRateLimit(String text, String? statusCode) {
    if (statusCode == '429') return true;
    return text.contains('rate limit') ||
        text.contains('too many requests') ||
        text.contains('over_email_send_rate_limit') ||
        text.contains('for security purposes, you can only request this after');
  }

  static bool _looksLikeInvalidOtp(String text) {
    return text.contains('token has expired') ||
        text.contains('otp_expired') ||
        text.contains('invalid otp') ||
        text.contains('invalid token') ||
        (text.contains('token') && text.contains('invalid')) ||
        (text.contains('otp') && text.contains('expired'));
  }

  static bool _looksLikeInvalidEmail(String text) {
    return text.contains('invalid email') ||
        text.contains('unable to validate email') ||
        text.contains('valid email address');
  }

  static bool _looksLikeAliasRestriction(String text) {
    return text.contains('aliases containing');
  }

  static bool _looksLikeDomainRestriction(String text, String? statusCode) {
    if (statusCode == '403') return true;
    return text.contains('domain not allowed') ||
        text.contains('domain is not allowed') ||
        text.contains('dtu email') ||
        text.contains('not allowed to sign up') ||
        text.contains('email domain') ||
        text.contains('allowed_domains');
  }

  @override
  String toString() => 'AuthFailure($type): $message';
}
