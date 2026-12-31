import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/hostels.dart';

class UserProfile {
  const UserProfile({
    required this.id,
    required this.email,
    required this.name,
    this.avatarUrl,
    this.createdAt,
    this.firstName,
    this.gender,
    this.residenceType,
    this.hostel,
  });

  final String id;
  final String email;
  final String name;
  final String? avatarUrl;
  final DateTime? createdAt;
  final String? firstName;
  final String? gender;
  final String? residenceType;
  final String? hostel;

  String get displayName {
    final trimmedFirst = (firstName ?? '').trim();
    if (trimmedFirst.isNotEmpty) return trimmedFirst;
    final trimmed = name.trim();
    if (trimmed.isNotEmpty) return trimmed;
    final prefix = email.split('@').first.trim();
    return prefix.isNotEmpty ? prefix : 'DTU Student';
  }

  /// Pre-fills first name for Google users; returns empty string for OTP users
  /// whose profile name is blank or merely their email prefix.
  String get suggestedFirstName {
    final saved = (firstName ?? '').trim();
    if (saved.length >= 2) {
      return saved.length > 30 ? saved.substring(0, 30) : saved;
    }

    final trimmedName = name.trim();
    final emailPrefix = email.split('@').first.trim().toLowerCase();
    if (trimmedName.isEmpty || trimmedName.toLowerCase() == emailPrefix) {
      return '';
    }

    final firstWord = trimmedName.split(RegExp(r'\s+')).first.trim();
    if (firstWord.length < 2) return '';
    return firstWord.length > 30 ? firstWord.substring(0, 30) : firstWord;
  }

  /// Profile is complete only when first_name, gender, residence_type (and a
  /// matching hostel for hostellers) are saved in the database.
  bool get isComplete {
    final trimmedFirst = (firstName ?? '').trim();
    if (trimmedFirst.length < 2 || trimmedFirst.length > 30) return false;
    if (gender != 'male' && gender != 'female') return false;
    if (residenceType == 'day_scholar') {
      return hostel == null;
    }
    if (residenceType == 'hosteller') {
      return DtuHostels.isValidForGender(gender: gender, hostel: hostel);
    }
    return false;
  }

  String get initials {
    final parts = displayName
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'DB';
    if (parts.length == 1) {
      return parts.first
          .substring(0, parts.first.length >= 2 ? 2 : 1)
          .toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] as String,
      email: (json['email'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      avatarUrl: json['avatar_url'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
      firstName: json['first_name'] as String?,
      gender: json['gender'] as String?,
      residenceType: json['residence_type'] as String?,
      hostel: json['hostel'] as String?,
    );
  }

  factory UserProfile.fromAuthUser(User user) {
    final metadata = user.userMetadata ?? const <String, dynamic>{};
    final email = user.email ?? '';
    final name = (metadata['full_name'] as String?) ??
        (metadata['name'] as String?) ??
        email.split('@').first;
    final avatarUrl = (metadata['avatar_url'] as String?) ??
        (metadata['picture'] as String?);

    return UserProfile(
      id: user.id,
      email: email,
      name: name,
      avatarUrl: avatarUrl,
      createdAt: DateTime.tryParse(user.createdAt),
    );
  }
}
