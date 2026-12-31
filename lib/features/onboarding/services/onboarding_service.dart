import 'package:shared_preferences/shared_preferences.dart';

class OnboardingService {
  static const String _hasSeenKey = 'has_seen_onboarding';

  Future<bool> hasSeenOnboarding() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_hasSeenKey) ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> markOnboardingSeen() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_hasSeenKey, true);
    } catch (_) {
      // Non-fatal: user can still proceed to login.
    }
  }
}
