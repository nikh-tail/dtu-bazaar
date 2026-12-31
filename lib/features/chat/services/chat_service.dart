import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/chat_models.dart';

class ChatService {
  ChatService({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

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

  Future<List<ConversationItem>> fetchConversations() async {
    final uid = currentUserId;
    if (uid == null) return const [];

    final rows = await _client
        .from('conversations')
        .select(
          'id, listing_id, buyer_id, seller_id, last_message, last_message_at, buyer_unread, seller_unread, listings(title, price, price_type, status, listing_images(thumb_url, position))',
        )
        .or('buyer_id.eq.$uid,seller_id.eq.$uid')
        .order('last_message_at', ascending: false);

    final list = (rows as List<dynamic>).whereType<Map<String, dynamic>>().toList();
    final otherIds = list.map((r) {
      final buyerId = r['buyer_id'] as String;
      return buyerId == uid ? (r['seller_id'] as String) : buyerId;
    });
    final names = await _fetchFirstNames(otherIds);

    return list.map((row) {
      final buyerId = row['buyer_id'] as String;
      final sellerId = row['seller_id'] as String;
      final isBuyer = buyerId == uid;
      final otherId = isBuyer ? sellerId : buyerId;
      final listing = row['listings'] as Map<String, dynamic>?;
      final price = (listing?['price'] as num?)?.toInt() ?? 0;
      final priceType = (listing?['price_type'] as String?) ?? 'fixed';
      final rawImages = (listing?['listing_images'] as List<dynamic>?) ?? const [];
      String? thumbUrl;
      if (rawImages.isNotEmpty) {
        final sorted = rawImages
            .whereType<Map<String, dynamic>>()
            .toList()
          ..sort(
            (a, b) => ((a['position'] as num?)?.toInt() ?? 0)
                .compareTo((b['position'] as num?)?.toInt() ?? 0),
          );
        thumbUrl = sorted.first['thumb_url'] as String?;
      }

      return ConversationItem(
        id: row['id'] as String,
        listingId: row['listing_id'] as String,
        listingTitle: (listing?['title'] as String?) ?? 'Listing',
        listingPriceLabel:
            (priceType == 'free' || price == 0) ? 'Free' : '₹$price',
        listingThumbUrl: thumbUrl,
        listingStatus: (listing?['status'] as String?) ?? 'active',
        buyerId: buyerId,
        sellerId: sellerId,
        otherUserId: otherId,
        otherUserFirstName: names[otherId] ?? 'Student',
        lastMessage: (row['last_message'] as String?) ?? '',
        lastMessageAt:
            DateTime.tryParse((row['last_message_at'] as String?) ?? '') ??
                DateTime.now(),
        unreadCount: ((isBuyer ? row['buyer_unread'] : row['seller_unread'])
                    as num?)
                ?.toInt() ??
            0,
        isBuyer: isBuyer,
      );
    }).toList();
  }

  Future<ConversationItem> getOrCreateConversation({
    required String listingId,
    required String sellerId,
  }) async {
    final uid = currentUserId;
    if (uid == null) throw Exception('Not signed in.');
    if (uid == sellerId) {
      throw Exception('You cannot chat with yourself.');
    }

    final existing = await _client
        .from('conversations')
        .select('id')
        .eq('listing_id', listingId)
        .eq('buyer_id', uid)
        .maybeSingle();

    final String conversationId;
    if (existing != null) {
      conversationId = existing['id'] as String;
    } else {
      final inserted = await _client
          .from('conversations')
          .insert({
            'listing_id': listingId,
            'buyer_id': uid,
            'seller_id': sellerId,
          })
          .select('id')
          .single();
      conversationId = inserted['id'] as String;
    }

    final all = await fetchConversations();
    return all.firstWhere((c) => c.id == conversationId);
  }

  Future<List<ChatMessage>> fetchMessages(String conversationId) async {
    final uid = currentUserId ?? '';
    final rows = await _client
        .from('messages')
        .select('id, conversation_id, sender_id, body, created_at')
        .eq('conversation_id', conversationId)
        .order('created_at', ascending: true)
        .limit(150);

    return (rows as List<dynamic>)
        .whereType<Map<String, dynamic>>()
        .map((r) => ChatMessage.fromJson(r, currentUserId: uid))
        .toList();
  }

  Future<void> sendMessage({
    required String conversationId,
    required String body,
  }) async {
    final uid = currentUserId;
    if (uid == null) throw Exception('Not signed in.');
    final trimmed = body.trim();
    if (trimmed.isEmpty) return;
    await _client.from('messages').insert({
      'conversation_id': conversationId,
      'sender_id': uid,
      'body': trimmed,
    });
  }

  Future<void> markConversationRead({
    required String conversationId,
    required bool isBuyer,
  }) async {
    await _client.from('conversations').update({
      isBuyer ? 'buyer_unread' : 'seller_unread': 0,
    }).eq('id', conversationId);
  }

  Future<List<ListingOffer>> fetchOffers(String conversationId) async {
    final uid = currentUserId ?? '';
    final rows = await _client
        .from('offers')
        .select(
          'id, conversation_id, listing_id, buyer_id, seller_id, amount, status, created_at',
        )
        .eq('conversation_id', conversationId)
        .order('created_at', ascending: false);

    return (rows as List<dynamic>)
        .whereType<Map<String, dynamic>>()
        .map((r) => ListingOffer.fromJson(r, currentUserId: uid))
        .toList();
  }

  Future<void> createOffer({
    required String conversationId,
    required String listingId,
    required String sellerId,
    required int amountInr,
  }) async {
    final uid = currentUserId;
    if (uid == null) throw Exception('Not signed in.');
    await _client.from('offers').insert({
      'conversation_id': conversationId,
      'listing_id': listingId,
      'buyer_id': uid,
      'seller_id': sellerId,
      'amount': amountInr,
      'status': 'pending',
    });
  }

  Future<void> respondToOffer({
    required String offerId,
    required String status, // 'accepted' or 'declined'
  }) async {
    await _client
        .from('offers')
        .update({'status': status})
        .eq('id', offerId);
  }

  RealtimeChannel subscribeToConversations({
    required void Function() onChanged,
  }) {
    return _client
        .channel('dtu_bazaar_conversations')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'conversations',
          callback: (_) => onChanged(),
        )
        .subscribe();
  }

  RealtimeChannel subscribeToThread({
    required String conversationId,
    required void Function(ChatMessage message) onNewMessage,
    required void Function() onOfferChanged,
  }) {
    final uid = currentUserId ?? '';
    return _client
        .channel('dtu_bazaar_thread_$conversationId')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'messages',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'conversation_id',
            value: conversationId,
          ),
          callback: (payload) {
            onNewMessage(
              ChatMessage.fromJson(payload.newRecord, currentUserId: uid),
            );
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'offers',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'conversation_id',
            value: conversationId,
          ),
          callback: (_) => onOfferChanged(),
        )
        .subscribe();
  }

  Future<void> unsubscribeChannel(RealtimeChannel? channel) async {
    if (channel == null) return;
    await _client.removeChannel(channel);
  }
}
