import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/chat_models.dart';
import '../services/chat_service.dart';

/// Manages conversations, unread counts, and Realtime subscriptions ONLY while
/// the app is in the foreground.
class ChatProvider extends ChangeNotifier with WidgetsBindingObserver {
  ChatProvider({ChatService? service}) : _service = service ?? ChatService() {
    WidgetsBinding.instance.addObserver(this);
  }

  final ChatService _service;

  List<ConversationItem> _conversations = [];
  bool _isLoading = false;
  String? _errorMessage;
  RealtimeChannel? _conversationsChannel;
  bool _isActiveSession = false;

  List<ConversationItem> get conversations => List.unmodifiable(_conversations);
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  ChatService get service => _service;

  int get totalUnreadCount =>
      _conversations.fold(0, (sum, c) => sum + c.unreadCount);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_isActiveSession) return;
    if (state == AppLifecycleState.resumed) {
      _subscribe();
      refreshConversations();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _unsubscribe();
    }
  }

  Future<void> startSession() async {
    if (_isActiveSession) return;
    _isActiveSession = true;
    await refreshConversations();
    _subscribe();
  }

  Future<void> clearSession() async {
    _isActiveSession = false;
    await _unsubscribe();
    _conversations = [];
    _errorMessage = null;
    notifyListeners();
  }

  void _subscribe() {
    if (_conversationsChannel != null) return;
    _conversationsChannel = _service.subscribeToConversations(
      onChanged: () {
        if (_isActiveSession) refreshConversations();
      },
    );
  }

  Future<void> _unsubscribe() async {
    final ch = _conversationsChannel;
    _conversationsChannel = null;
    await _service.unsubscribeChannel(ch);
  }

  Future<void> refreshConversations() async {
    _isLoading = _conversations.isEmpty;
    _errorMessage = null;
    notifyListeners();

    try {
      _conversations = await _service.fetchConversations();
    } catch (_) {
      _errorMessage = 'Could not load chats right now. Pull to refresh.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<ConversationItem> openOrCreateChat({
    required String listingId,
    required String sellerId,
  }) async {
    final convo = await _service.getOrCreateConversation(
      listingId: listingId,
      sellerId: sellerId,
    );
    await refreshConversations();
    return convo;
  }

  Future<void> markRead(ConversationItem convo) async {
    if (convo.unreadCount == 0) return;
    _conversations = _conversations
        .map((c) => c.id == convo.id ? c.copyWith(unreadCount: 0) : c)
        .toList();
    notifyListeners();
    try {
      await _service.markConversationRead(
        conversationId: convo.id,
        isBuyer: convo.isBuyer,
      );
    } catch (_) {}
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _unsubscribe();
    super.dispose();
  }
}
