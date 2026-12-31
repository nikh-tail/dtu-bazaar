import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/marketplace_models.dart';
import '../services/image_compression_service.dart';
import '../services/imagekit_service.dart';

/// Single Supabase data source for listings, images, saved items, wanted posts,
/// reports, and blocks. Uses ImageKit (via `imagekit-auth` Edge Function) for
/// new image uploads and deletions, keeping backward compatibility with legacy
/// Supabase Storage rows.
class MarketplaceRepository {
  MarketplaceRepository({
    SupabaseClient? client,
    ImageCompressionService? compressionService,
    ImageKitService? imageKitService,
  })  : _client = client ?? Supabase.instance.client,
        _compression = compressionService ?? ImageCompressionService(),
        _imageKit = imageKitService ?? ImageKitService();

  final SupabaseClient _client;
  final ImageCompressionService _compression;
  final ImageKitService _imageKit;

  static const String _bucket = 'listing-images';
  static const int pageSize = 20;

  static const String _listingSelect =
      'id, seller_id, title, description, category, condition, price, price_type, meetup_spot, status, created_at, listing_images(id, image_url, thumb_url, storage_path, thumb_path, position, provider, file_id)';

  String? get currentUserId => _client.auth.currentUser?.id;

  Future<Map<String, String>> _fetchFirstNames(Iterable<String> userIds) async {
    final unique = userIds.where((id) => id.isNotEmpty).toSet().toList();
    if (unique.isEmpty) return const {};
    try {
      final rows = await _client.rpc(
        'get_display_names',
        params: {'user_ids': unique},
      );
      final map = <String, String>{};
      if (rows is List) {
        for (final row in rows) {
          if (row is Map<String, dynamic>) {
            final id = row['id'] as String?;
            final name = row['first_name'] as String?;
            if (id != null && name != null && name.trim().isNotEmpty) {
              map[id] = name.trim();
            }
          }
        }
      }
      return map;
    } catch (_) {
      return const {};
    }
  }

  Future<List<ListingItem>> _hydrateListings(List<dynamic> rows) async {
    final uid = currentUserId ?? '';
    final list = rows.whereType<Map<String, dynamic>>().toList();
    final names = await _fetchFirstNames(
      list.map((r) => (r['seller_id'] as String?) ?? ''),
    );
    return list
        .map(
          (row) => ListingItem.fromJson(
            row,
            currentUserId: uid,
            sellerFirstName:
                names[row['seller_id'] as String? ?? ''] ?? 'Student',
          ),
        )
        .toList();
  }

  Future<List<ListingItem>> fetchListings({
    String? categoryId,
    List<String>? categoryIds,
    HomeFilter? filter,
    ListingSort sort = ListingSort.newest,
    String searchQuery = '',
    int page = 0,
  }) async {
    var query = _client
        .from('listings')
        .select(_listingSelect)
        .eq('status', 'active')
        .eq('is_hidden', false);

    if (categoryIds != null && categoryIds.isNotEmpty) {
      query = query.inFilter('category', categoryIds);
    } else if (categoryId != null && categoryId.isNotEmpty) {
      query = query.eq('category', categoryId);
    }

    if (filter != null) {
      switch (filter) {
        case HomeFilter.under500:
          query = query.gt('price', 0).lte('price', 500);
        case HomeFilter.free:
          query = query.eq('price_type', 'free');
        case HomeFilter.negotiable:
          query = query.eq('price_type', 'negotiable');
        case HomeFilter.justListed:
          final since =
              DateTime.now().subtract(const Duration(hours: 24)).toUtc();
          query = query.gte('created_at', since.toIso8601String());
      }
    }

    final trimmed = searchQuery.trim();
    if (trimmed.isNotEmpty) {
      final safe = trimmed.replaceAll(',', ' ');
      query = query.or('title.ilike.%$safe%,description.ilike.%$safe%');
    }

    final ordered = switch (sort) {
      ListingSort.newest => query.order('created_at', ascending: false),
      ListingSort.priceLow => query.order('price', ascending: true),
      ListingSort.priceHigh => query.order('price', ascending: false),
    };

    final from = page * pageSize;
    final to = from + pageSize - 1;
    final rows = await ordered.range(from, to);
    return _hydrateListings(rows as List<dynamic>);
  }

  Future<List<ListingItem>> fetchMyListings() async {
    final uid = currentUserId;
    if (uid == null) return const [];
    final rows = await _client
        .from('listings')
        .select(_listingSelect)
        .eq('seller_id', uid)
        .neq('status', 'deleted')
        .order('created_at', ascending: false);
    return _hydrateListings(rows as List<dynamic>);
  }

  Future<ListingItem?> fetchListingById(String listingId) async {
    final row = await _client
        .from('listings')
        .select(_listingSelect)
        .eq('id', listingId)
        .maybeSingle();
    if (row == null) return null;
    final hydrated = await _hydrateListings([row]);
    return hydrated.isNotEmpty ? hydrated.first : null;
  }

  Future<Set<String>> fetchSavedIds() async {
    final uid = currentUserId;
    if (uid == null) return <String>{};
    final rows = await _client
        .from('saved_items')
        .select('listing_id')
        .eq('user_id', uid);
    return (rows as List<dynamic>)
        .whereType<Map<String, dynamic>>()
        .map((r) => r['listing_id'] as String)
        .toSet();
  }

  Future<List<ListingItem>> fetchSavedListings() async {
    final ids = await fetchSavedIds();
    if (ids.isEmpty) return const [];
    final rows = await _client
        .from('listings')
        .select(_listingSelect)
        .inFilter('id', ids.toList())
        .neq('status', 'deleted')
        .order('created_at', ascending: false);
    return _hydrateListings(rows as List<dynamic>);
  }

  Future<void> setSaved(String listingId, {required bool saved}) async {
    final uid = currentUserId;
    if (uid == null) return;
    if (saved) {
      await _client.from('saved_items').upsert({
        'user_id': uid,
        'listing_id': listingId,
      });
    } else {
      await _client
          .from('saved_items')
          .delete()
          .eq('user_id', uid)
          .eq('listing_id', listingId);
    }
  }

  /// Draft-first ImageKit upload workflow:
  /// 1. Insert listing as `draft`.
  /// 2. Compress each photo to WebP (~100–200 KB) and upload to ImageKit using
  ///    a short-lived server-signed token from `imagekit-auth`.
  /// 3. Insert `listing_images` metadata rows with CDN detail & thumbnail URLs.
  /// 4. Publish listing (`status = 'active'`).
  /// On any failure, deletes uploaded ImageKit files + draft row (no orphans).
  Future<ListingItem> createListing({
    required String title,
    required String description,
    required String categoryId,
    required String condition,
    required int priceInr,
    required String priceType,
    required String meetupSpot,
    required List<String> localPhotoPaths,
  }) async {
    final uid = currentUserId;
    if (uid == null) throw Exception('You must be signed in to post.');

    final uploadedFileIds = <String>[];
    String? createdListingId;

    try {
      final inserted = await _client
          .from('listings')
          .insert({
            'seller_id': uid,
            'title': title.trim(),
            'description': description.trim(),
            'category': categoryId,
            'condition': condition,
            'price': priceType == 'free' ? 0 : priceInr,
            'price_type': priceType,
            'meetup_spot': meetupSpot.trim(),
            'status': 'draft',
          })
          .select('id')
          .single();

      createdListingId = inserted['id'] as String;

      final stamp = DateTime.now().millisecondsSinceEpoch;
      final imageRecords = <Map<String, dynamic>>[];

      for (var i = 0; i < localPhotoPaths.length; i++) {
        final photo = await _compression.compressForUpload(localPhotoPaths[i]);
        final fileName = 'img_${stamp}_$i.${photo.extension}';

        final uploaded = await _imageKit.uploadListingImage(
          listingId: createdListingId,
          bytes: photo.bytes,
          fileName: fileName,
        );
        uploadedFileIds.add(uploaded.fileId);

        imageRecords.add({
          'listing_id': createdListingId,
          'owner_id': uid,
          'provider': 'imagekit',
          'file_id': uploaded.fileId,
          'image_url': uploaded.url,
          'thumb_url': uploaded.thumbUrl,
          'storage_path': uploaded.filePath,
          'thumb_path': uploaded.filePath,
          'mime_type': photo.mimeType,
          'width': uploaded.width,
          'height': uploaded.height,
          'file_size': uploaded.size ?? photo.bytes.lengthInBytes,
          'position': i,
        });
      }

      await _client.from('listing_images').insert(imageRecords);
      await _client
          .from('listings')
          .update({'status': 'active'})
          .eq('id', createdListingId);

      final hydrated = await fetchListingById(createdListingId);
      if (hydrated == null) {
        throw Exception('Listing was created but could not be reloaded.');
      }
      return hydrated;
    } catch (error) {
      // Clean up orphan ImageKit files and draft DB row on failure.
      if (uploadedFileIds.isNotEmpty) {
        try {
          await _imageKit.deleteFiles(
            fileIds: uploadedFileIds,
            listingId: createdListingId,
          );
        } catch (_) {}
      }
      if (createdListingId != null) {
        try {
          await _client.from('listings').delete().eq('id', createdListingId);
        } catch (_) {}
      }
      rethrow;
    }
  }

  Future<ListingItem> updateListing({
    required String listingId,
    required String title,
    required String description,
    required String categoryId,
    required String condition,
    required int priceInr,
    required String priceType,
    required String meetupSpot,
  }) async {
    await _client.from('listings').update({
      'title': title.trim(),
      'description': description.trim(),
      'category': categoryId,
      'condition': condition,
      'price': priceType == 'free' ? 0 : priceInr,
      'price_type': priceType,
      'meetup_spot': meetupSpot.trim(),
    }).eq('id', listingId);

    final updated = await fetchListingById(listingId);
    if (updated == null) throw Exception('Could not reload updated listing.');
    return updated;
  }

  Future<void> markAsSold(String listingId) async {
    await _client
        .from('listings')
        .update({'status': 'sold'})
        .eq('id', listingId);
  }

  Future<void> deleteListingWithImages(ListingItem listing) async {
    final imageKitIds = <String>[];
    final legacyPaths = <String>[];

    for (final img in listing.images) {
      if (img.provider == 'imagekit' && (img.fileId ?? '').isNotEmpty) {
        imageKitIds.add(img.fileId!);
      } else {
        if (img.storagePath.isNotEmpty) legacyPaths.add(img.storagePath);
        if (img.thumbPath.isNotEmpty) legacyPaths.add(img.thumbPath);
      }
    }

    if (imageKitIds.isNotEmpty) {
      try {
        await _imageKit.deleteFiles(
          fileIds: imageKitIds,
          listingId: listing.id,
        );
      } catch (_) {}
    }
    if (legacyPaths.isNotEmpty) {
      try {
        await _client.storage.from(_bucket).remove(legacyPaths);
      } catch (_) {}
    }
    await _client.from('listings').delete().eq('id', listing.id);
  }

  Future<List<WantedItem>> fetchWantedPosts() async {
    final uid = currentUserId ?? '';
    final rows = await _client
        .from('wanted_posts')
        .select('id, user_id, title, budget_label, category, note, status, created_at')
        .eq('status', 'active')
        .order('created_at', ascending: false)
        .limit(30);
    final list = (rows as List<dynamic>).whereType<Map<String, dynamic>>().toList();
    final names = await _fetchFirstNames(
      list.map((r) => (r['user_id'] as String?) ?? ''),
    );
    return list
        .map(
          (row) => WantedItem.fromJson(
            row,
            currentUserId: uid,
            requesterFirstName:
                names[row['user_id'] as String? ?? ''] ?? 'Student',
          ),
        )
        .toList();
  }

  Future<void> createWantedPost({
    required String title,
    required String budgetLabel,
    required String categoryId,
    required String note,
  }) async {
    final uid = currentUserId;
    if (uid == null) throw Exception('Not signed in.');
    await _client.from('wanted_posts').insert({
      'user_id': uid,
      'title': title.trim(),
      'budget_label': budgetLabel.trim(),
      'category': categoryId,
      'note': note.trim(),
    });
  }

  Future<void> deleteWantedPost(String id) async {
    await _client.from('wanted_posts').delete().eq('id', id);
  }

  Future<void> reportListing({
    required String listingId,
    required String reason,
  }) async {
    final uid = currentUserId;
    if (uid == null) return;
    await _client.from('reports').upsert(
      {
        'listing_id': listingId,
        'reporter_id': uid,
        'reason': reason,
      },
      onConflict: 'listing_id,reporter_id',
    );
  }

  Future<void> blockUser(String blockedUserId) async {
    final uid = currentUserId;
    if (uid == null || uid == blockedUserId) return;
    await _client.from('blocked_users').upsert({
      'blocker_id': uid,
      'blocked_id': blockedUserId,
    });
  }
}
