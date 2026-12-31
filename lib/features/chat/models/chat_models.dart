import '../../home/models/marketplace_models.dart';

class ConversationItem {
  const ConversationItem({
    required this.id,
    required this.listingId,
    required this.listingTitle,
    required this.listingPriceLabel,
    required this.listingThumbUrl,
    required this.listingStatus,
    required this.buyerId,
    required this.sellerId,
    required this.otherUserId,
    required this.otherUserFirstName,
    required this.lastMessage,
    required this.lastMessageAt,
    required this.unreadCount,
    required this.isBuyer,
  });

  final String id;
  final String listingId;
  final String listingTitle;
  final String listingPriceLabel;
  final String? listingThumbUrl;
  final String listingStatus;
  final String buyerId;
  final String sellerId;
  final String otherUserId;
  final String otherUserFirstName;
  final String lastMessage;
  final DateTime lastMessageAt;
  final int unreadCount;
  final bool isBuyer;

  String get timeLabel => formatRelativeTime(lastMessageAt);

  String get otherInitials {
    final t = otherUserFirstName.trim();
    if (t.isEmpty) return 'ST';
    return t.substring(0, t.length >= 2 ? 2 : 1).toUpperCase();
  }

  ConversationItem copyWith({
    String? lastMessage,
    DateTime? lastMessageAt,
    int? unreadCount,
  }) {
    return ConversationItem(
      id: id,
      listingId: listingId,
      listingTitle: listingTitle,
      listingPriceLabel: listingPriceLabel,
      listingThumbUrl: listingThumbUrl,
      listingStatus: listingStatus,
      buyerId: buyerId,
      sellerId: sellerId,
      otherUserId: otherUserId,
      otherUserFirstName: otherUserFirstName,
      lastMessage: lastMessage ?? this.lastMessage,
      lastMessageAt: lastMessageAt ?? this.lastMessageAt,
      unreadCount: unreadCount ?? this.unreadCount,
      isBuyer: isBuyer,
    );
  }
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.body,
    required this.createdAt,
    required this.isMine,
  });

  final String id;
  final String conversationId;
  final String senderId;
  final String body;
  final DateTime createdAt;
  final bool isMine;

  String get timeLabel => formatRelativeTime(createdAt);

  factory ChatMessage.fromJson(
    Map<String, dynamic> json, {
    required String currentUserId,
  }) {
    final senderId = json['sender_id'] as String;
    return ChatMessage(
      id: json['id'] as String,
      conversationId: json['conversation_id'] as String,
      senderId: senderId,
      body: (json['body'] as String?) ?? '',
      createdAt: DateTime.tryParse((json['created_at'] as String?) ?? '') ??
          DateTime.now(),
      isMine: senderId == currentUserId,
    );
  }
}

class ListingOffer {
  const ListingOffer({
    required this.id,
    required this.conversationId,
    required this.listingId,
    required this.buyerId,
    required this.sellerId,
    required this.amountInr,
    required this.status,
    required this.createdAt,
    required this.isBuyer,
  });

  final String id;
  final String conversationId;
  final String listingId;
  final String buyerId;
  final String sellerId;
  final int amountInr;
  final String status; // 'pending', 'accepted', 'declined', 'withdrawn'
  final DateTime createdAt;
  final bool isBuyer;

  bool get isPending => status == 'pending';
  bool get isAccepted => status == 'accepted';
  bool get isDeclined => status == 'declined';

  factory ListingOffer.fromJson(
    Map<String, dynamic> json, {
    required String currentUserId,
  }) {
    final buyerId = json['buyer_id'] as String;
    return ListingOffer(
      id: json['id'] as String,
      conversationId: json['conversation_id'] as String,
      listingId: json['listing_id'] as String,
      buyerId: buyerId,
      sellerId: json['seller_id'] as String,
      amountInr: (json['amount'] as num?)?.toInt() ?? 0,
      status: (json['status'] as String?) ?? 'pending',
      createdAt: DateTime.tryParse((json['created_at'] as String?) ?? '') ??
          DateTime.now(),
      isBuyer: buyerId == currentUserId,
    );
  }
}
