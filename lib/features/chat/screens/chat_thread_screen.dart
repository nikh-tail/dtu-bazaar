import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/tactile_primary_button.dart';
import '../../home/providers/home_provider.dart';
import '../models/chat_models.dart';
import '../providers/chat_provider.dart';

class ChatThreadScreen extends StatefulWidget {
  const ChatThreadScreen({
    super.key,
    required this.conversation,
  });

  final ConversationItem conversation;

  @override
  State<ChatThreadScreen> createState() => _ChatThreadScreenState();
}

class _ChatThreadScreenState extends State<ChatThreadScreen> {
  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  List<ChatMessage> _messages = [];
  List<ListingOffer> _offers = [];
  bool _isLoading = true;
  bool _isSending = false;
  RealtimeChannel? _channel;

  static const List<String> _quickReplies = [
    'Is this still available?',
    'Can we meet at Main Gate?',
    'Final price?',
    'I can pick it up today.',
  ];

  @override
  void initState() {
    super.initState();
    _loadAndSubscribe();
  }

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    final ch = _channel;
    _channel = null;
    if (ch != null) {
      context.read<ChatProvider>().service.unsubscribeChannel(ch);
    }
    super.dispose();
  }

  Future<void> _loadAndSubscribe() async {
    final chat = context.read<ChatProvider>();
    final service = chat.service;
    final cid = widget.conversation.id;

    try {
      final results = await Future.wait([
        service.fetchMessages(cid),
        service.fetchOffers(cid),
      ]);
      if (!mounted) return;
      setState(() {
        _messages = results[0] as List<ChatMessage>;
        _offers = results[1] as List<ListingOffer>;
        _isLoading = false;
      });
      await chat.markRead(widget.conversation);
      _scrollToBottom();
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }

    _channel = service.subscribeToThread(
      conversationId: cid,
      onNewMessage: (msg) {
        if (!mounted) return;
        if (_messages.any((m) => m.id == msg.id)) return;
        setState(() => _messages = [..._messages, msg]);
        _scrollToBottom();
        chat.markRead(widget.conversation);
      },
      onOfferChanged: () async {
        final refreshed = await service.fetchOffers(cid);
        if (!mounted) return;
        setState(() => _offers = refreshed);
      },
    );
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _sendText(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || _isSending) return;
    setState(() => _isSending = true);
    _inputController.clear();
    try {
      await context.read<ChatProvider>().service.sendMessage(
            conversationId: widget.conversation.id,
            body: trimmed,
          );
    } catch (_) {
      if (!mounted) return;
      _showSnack('Message could not be sent. Please try again.');
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  Future<void> _openOfferSheet() async {
    final amountController = TextEditingController();
    final submitted = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        final bottomInset = MediaQuery.viewInsetsOf(sheetCtx).bottom;
        return Padding(
          padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottomInset),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Make an offer',
                style: Theme.of(sheetCtx).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                'Listed at ${widget.conversation.listingPriceLabel}',
                style: Theme.of(sheetCtx).textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: amountController,
                autofocus: true,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(6),
                ],
                decoration: const InputDecoration(
                  prefixText: '₹ ',
                  labelText: 'Your offer amount',
                ),
              ),
              const SizedBox(height: 16),
              TactilePrimaryButton(
                label: 'Send offer',
                onPressed: () {
                  final amt = int.tryParse(amountController.text.trim());
                  if (amt == null || amt < 1 || amt > 100000) return;
                  Navigator.of(sheetCtx).pop(amt);
                },
              ),
            ],
          ),
        );
      },
    );

    if (submitted == null || !mounted) return;
    try {
      await context.read<ChatProvider>().service.createOffer(
            conversationId: widget.conversation.id,
            listingId: widget.conversation.listingId,
            sellerId: widget.conversation.sellerId,
            amountInr: submitted,
          );
      _showSnack('Offer of ₹$submitted sent.');
    } catch (_) {
      _showSnack('Could not send offer. Please try again.');
    }
  }

  Future<void> _respondOffer(ListingOffer offer, String status) async {
    try {
      await context.read<ChatProvider>().service.respondToOffer(
            offerId: offer.id,
            status: status,
          );
      _showSnack(status == 'accepted' ? 'Offer accepted.' : 'Offer declined.');
    } catch (_) {
      _showSnack('Could not update offer. Please try again.');
    }
  }

  Future<void> _handleBlockUser() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text('Block ${widget.conversation.otherUserFirstName}?'),
        content: const Text(
          'You will no longer see their listings or messages.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Block'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await context
          .read<HomeProvider>()
          .blockUser(widget.conversation.otherUserId);
      if (!mounted) return;
      _showSnack('User blocked.');
      Navigator.of(context).pop();
    } catch (_) {
      _showSnack('Could not block user.');
    }
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final convo = widget.conversation;
    final latestOffer = _offers.isNotEmpty ? _offers.first : null;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              convo.otherUserFirstName,
              style: textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            Text(
              '${convo.listingTitle} • ${convo.listingPriceLabel}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.labelSmall?.copyWith(
                color: AppColors.emerald,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        actions: [
          if (convo.isBuyer && convo.listingStatus == 'active')
            TextButton(
              onPressed: _openOfferSheet,
              style: TextButton.styleFrom(foregroundColor: AppColors.emerald),
              child: const Text('Offer'),
            ),
          PopupMenuButton<String>(
            onSelected: (value) async {
              if (value == 'block') {
                await _handleBlockUser();
              } else if (value == 'report') {
                try {
                  await context.read<HomeProvider>().reportListing(
                        convo.listingId,
                        'Reported from chat',
                      );
                  if (mounted) _showSnack('Listing reported.');
                } catch (_) {
                  if (mounted) _showSnack('Could not submit report.');
                }
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'report',
                child: Text('Report listing'),
              ),
              PopupMenuItem(
                value: 'block',
                child: Text('Block user'),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          if (latestOffer != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: AppCard(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppColors.emeraldSoft,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.local_offer_rounded,
                        color: AppColors.emerald,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Offer: ₹${latestOffer.amountInr}',
                            style: textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            latestOffer.isPending
                                ? (latestOffer.isBuyer
                                    ? 'Waiting for seller response'
                                    : 'Accept or decline this offer')
                                : (latestOffer.isAccepted
                                    ? 'Accepted'
                                    : 'Declined'),
                            style: textTheme.labelSmall?.copyWith(
                              color: latestOffer.isAccepted
                                  ? AppColors.emerald
                                  : (latestOffer.isDeclined
                                      ? AppColors.error
                                      : AppColors.textSecondary),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!latestOffer.isBuyer && latestOffer.isPending) ...[
                      TextButton(
                        onPressed: () =>
                            _respondOffer(latestOffer, 'declined'),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.error,
                          minimumSize: Size.zero,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                        child: const Text('Decline'),
                      ),
                      TextButton(
                        onPressed: () =>
                            _respondOffer(latestOffer, 'accepted'),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.emerald,
                          minimumSize: Size.zero,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                        child: const Text('Accept'),
                      ),
                    ],
                  ],
                ),
              ),
            ),

          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.emerald),
                  )
                : _messages.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            'Say hello or tap a quick reply below.',
                            style: textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      )
                    : ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                        itemCount: _messages.length,
                        itemBuilder: (_, index) {
                          final msg = _messages[index];
                          return _MessageBubble(message: msg);
                        },
                      ),
          ),

          // Quick reply chips
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _quickReplies.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, index) {
                final reply = _quickReplies[index];
                return ActionChip(
                  label: Text(reply),
                  backgroundColor: AppColors.surface,
                  side: const BorderSide(color: AppColors.border),
                  labelStyle: textTheme.labelSmall?.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                  onPressed: () => _sendText(reply),
                );
              },
            ),
          ),
          const SizedBox(height: 8),

          // Message composer
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _inputController,
                      minLines: 1,
                      maxLines: 4,
                      textCapitalization: TextCapitalization.sentences,
                      onSubmitted: _sendText,
                      decoration: InputDecoration(
                        hintText: 'Write a message...',
                        filled: true,
                        fillColor: AppColors.background,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(22),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Material(
                    color: AppColors.primary,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: _isSending
                          ? null
                          : () => _sendText(_inputController.text),
                      child: const SizedBox(
                        width: 44,
                        height: 44,
                        child: Icon(
                          Icons.send_rounded,
                          color: AppColors.textPrimary,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final align =
        message.isMine ? CrossAxisAlignment.end : CrossAxisAlignment.start;
    final bg = message.isMine ? AppColors.emerald : AppColors.surface;
    final fg = message.isMine ? AppColors.white : AppColors.textPrimary;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: align,
        children: [
          Container(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.sizeOf(context).width * 0.76,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(16),
              border: message.isMine
                  ? null
                  : Border.all(color: AppColors.border),
            ),
            child: Text(
              message.body,
              style: textTheme.bodyMedium?.copyWith(color: fg, height: 1.35),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            message.timeLabel,
            style: textTheme.labelSmall?.copyWith(
              color: AppColors.textSecondary,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}
