import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class SellDraft {
  const SellDraft({
    this.categoryId,
    this.photoPaths = const [],
    this.title = '',
    this.description = '',
    this.condition,
    this.isFree = false,
    this.isNegotiable = false,
    this.priceText = '',
    this.meetupSpot,
    this.customSpot = '',
    this.stepIndex = 0,
  });

  final String? categoryId;
  final List<String> photoPaths;
  final String title;
  final String description;
  final String? condition;
  final bool isFree;
  final bool isNegotiable;
  final String priceText;
  final String? meetupSpot;
  final String customSpot;
  final int stepIndex;

  Map<String, dynamic> toJson() => {
        'categoryId': categoryId,
        'photoPaths': photoPaths,
        'title': title,
        'description': description,
        'condition': condition,
        'isFree': isFree,
        'isNegotiable': isNegotiable,
        'priceText': priceText,
        'meetupSpot': meetupSpot,
        'customSpot': customSpot,
        'stepIndex': stepIndex,
      };

  factory SellDraft.fromJson(Map<String, dynamic> json) => SellDraft(
        categoryId: json['categoryId'] as String?,
        photoPaths: ((json['photoPaths'] as List<dynamic>?) ?? const [])
            .whereType<String>()
            .toList(),
        title: (json['title'] as String?) ?? '',
        description: (json['description'] as String?) ?? '',
        condition: json['condition'] as String?,
        isFree: (json['isFree'] as bool?) ?? false,
        isNegotiable: (json['isNegotiable'] as bool?) ?? false,
        priceText: (json['priceText'] as String?) ?? '',
        meetupSpot: json['meetupSpot'] as String?,
        customSpot: (json['customSpot'] as String?) ?? '',
        stepIndex: ((json['stepIndex'] as num?)?.toInt() ?? 0).clamp(0, 5),
      );
}

class SellDraftService {
  static const String _key = 'sell_draft_v1';

  Future<void> saveDraft(SellDraft draft) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, jsonEncode(draft.toJson()));
    } catch (_) {
      // Non-fatal local draft persistence error.
    }
  }

  Future<SellDraft?> loadDraft() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return SellDraft.fromJson(decoded);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<void> clearDraft() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_key);
    } catch (_) {
      // Non-fatal.
    }
  }
}
