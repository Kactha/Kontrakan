import 'dart:async';
import 'package:flutter/material.dart';
import '../config/supabase_config.dart';
import '../data/mock_data.dart';
import '../models/auth_session.dart';
import '../models/chat_model.dart';
import '../services/supabase_service.dart';
import '../theme/app_theme.dart';
import '../utils/web_actions.dart';

class ChatRoomScreen extends StatefulWidget {
  final ChatConversationModel conversation;
  final UserSession session;

  const ChatRoomScreen({
    super.key,
    required this.conversation,
    required this.session,
  });

  @override
  State<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends State<ChatRoomScreen> {
  final TextEditingController _msgCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  Timer? _syncTimer;
  bool _isSending = false;

  ChatConversationModel get _conversation {
    final idx = MockData.chatConversations.indexWhere(
      (c) => c.id == widget.conversation.id,
    );
    return idx != -1 ? MockData.chatConversations[idx] : widget.conversation;
  }

  List<String> get _quickReplies {
    if (widget.session.role == UserRole.buyer) {
      return const [
        'Apakah unit masih tersedia?',
        'Bisa survei besok?',
        'Bisa sewa patungan?',
      ];
    }
    return const [
      'Unit masih tersedia, silakan survei.',
      'Kunci ada di keybox, PIN dikirim setelah konfirmasi.',
      'Bisa sewa bulanan & patungan.',
    ];
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _markMessagesRead();
    });
    _syncFromSupabase();
    if (SupabaseConfig.isConfigured && SupabaseConfig.accessToken != null) {
      _syncTimer = Timer.periodic(
        const Duration(milliseconds: 1500),
        (_) => _syncFromSupabase(),
      );
    }
  }

  @override
  void dispose() {
    _syncTimer?.cancel();
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _markMessagesRead() {
    final conv = _conversation;
    var changed = false;
    for (var i = 0; i < conv.messages.length; i++) {
      final m = conv.messages[i];
      if (m.senderRole != widget.session.role && !m.isRead) {
        conv.messages[i] = m.copyWith(isRead: true);
        changed = true;
      }
    }
    if (changed) {
      MockData.notifyChanged();
    }
  }

  Future<void> _syncFromSupabase() async {
    if (!SupabaseConfig.isConfigured || SupabaseConfig.accessToken == null) {
      return;
    }
    final remote = await SupabaseService.fetchMessages(_conversation.id);
    if (!mounted || remote == null) return;
    final local = _conversation.messages;
    final hasChanged = remote.length != local.length ||
        (remote.isNotEmpty &&
            local.isNotEmpty &&
            (remote.last.id != local.last.id ||
                remote.last.isRead != local.last.isRead));
    if (hasChanged) {
      final grew = remote.length > local.length;
      setState(() {
        _conversation.messages
          ..clear()
          ..addAll(remote);
      });
      _markMessagesRead();
      if (grew) _scrollToBottom();
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage([String? presetText]) async {
    final text = (presetText ?? _msgCtrl.text).trim();
    if (text.isEmpty || _isSending) return;

    setState(() => _isSending = true);
    _msgCtrl.clear();

    final conv = _conversation;
    final msg = ChatMessageModel(
      id: 'msg-${DateTime.now().millisecondsSinceEpoch}',
      senderId: widget.session.id,
      senderName: widget.session.name,
      senderRole: widget.session.role,
      text: text,
      timestamp: DateTime.now(),
      isRead: false,
    );

    conv.messages.add(msg);
    MockData.notifyChanged();
    _scrollToBottom();

    if (SupabaseConfig.isConfigured) {
      await SupabaseService.sendMessage(conversation: conv, message: msg);
    }

    if (mounted) {
      setState(() => _isSending = false);
    }
  }

  String _formatTime(DateTime dt) {
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    final conv = _conversation;
    final isBuyer = widget.session.role == UserRole.buyer;
    final peerName = isBuyer ? conv.ownerName : conv.buyerName;
    final peerRole = isBuyer ? 'Pemilik Kontrakan' : 'Calon Penyewa';

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            CircleAvatar(
              radius: 17,
              backgroundColor: AppTheme.primarySubtle,
              child: Text(
                peerName.isNotEmpty ? peerName[0].toUpperCase() : '?',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.primaryDark,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    peerName,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    '$peerRole • ${SupabaseConfig.isConfigured ? "Supabase Live" : "Tersimpan Lokal"}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppTheme.textSecondary,
                      fontWeight: FontWeight.w400,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: Center(
              child: TextButton.icon(
                style: TextButton.styleFrom(
                  backgroundColor: const Color(0xFFDCFCE7),
                  foregroundColor: const Color(0xFF15803D),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  minimumSize: const Size(0, 32),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                    side: const BorderSide(color: Color(0xFF86EFAC)),
                  ),
                ),
                icon: const Icon(Icons.chat_rounded, size: 15),
                label: const Text(
                  'Chat WA',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                ),
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  final url = buildWhatsAppUrl(
                    kOfficialWhatsAppNumber,
                    'Halo, saya ingin bertanya mengenai kontrakan "${conv.kontrakanTitle}" di KontrakanKita.',
                  );
                  final ok = await openExternalUrl(url);
                  if (!mounted) return;
                  if (!ok) {
                    messenger.showSnackBar(
                      const SnackBar(
                        content: Text('WhatsApp: $kOfficialWhatsAppNumber'),
                      ),
                    );
                  }
                },
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Unit context bar
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: const BoxDecoration(
              color: AppTheme.surface,
              border: Border(bottom: BorderSide(color: AppTheme.border)),
            ),
            child: Row(
              children: [
                const Icon(Icons.apartment_outlined,
                    size: 16, color: AppTheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    conv.kontrakanTitle,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),

          // Messages List
          Expanded(
            child: ValueListenableBuilder<int>(
              valueListenable: MockData.version,
              builder: (context, _, _) {
                final messages = _conversation.messages;
                if (messages.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.chat_bubble_outline,
                              size: 40, color: AppTheme.textMuted),
                          const SizedBox(height: 10),
                          Text(
                            'Mulai percakapan dengan $peerName',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textPrimary,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Tanyakan ketersediaan, biaya listrik/air, atau jadwal survei langsung.',
                            style: TextStyle(
                                fontSize: 12, color: AppTheme.textSecondary),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  controller: _scrollCtrl,
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
                  itemCount: messages.length,
                  itemBuilder: (context, idx) {
                    final m = messages[idx];
                    final isMine = m.senderId == widget.session.id ||
                        m.senderRole == widget.session.role;
                    return Align(
                      alignment:
                          isMine ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        constraints: const BoxConstraints(maxWidth: 280),
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: isMine ? AppTheme.primary : AppTheme.surface,
                          borderRadius: BorderRadius.only(
                            topLeft: const Radius.circular(12),
                            topRight: const Radius.circular(12),
                            bottomLeft: Radius.circular(isMine ? 12 : 2),
                            bottomRight: Radius.circular(isMine ? 2 : 12),
                          ),
                          border: isMine
                              ? null
                              : Border.all(color: AppTheme.border, width: 1),
                        ),
                        child: Column(
                          crossAxisAlignment: isMine
                              ? CrossAxisAlignment.end
                              : CrossAxisAlignment.start,
                          children: [
                            Text(
                              m.text,
                              style: TextStyle(
                                fontSize: 13,
                                color: isMine
                                    ? Colors.white
                                    : AppTheme.textPrimary,
                                height: 1.35,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  _formatTime(m.timestamp),
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: isMine
                                        ? Colors.white70
                                        : AppTheme.textMuted,
                                  ),
                                ),
                                if (isMine) ...[
                                  const SizedBox(width: 4),
                                  Icon(
                                    m.isRead
                                        ? Icons.done_all_rounded
                                        : Icons.check_rounded,
                                    size: 13,
                                    color: Colors.white70,
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),

          // Quick Reply Chips
          SizedBox(
            height: 38,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              scrollDirection: Axis.horizontal,
              itemCount: _quickReplies.length,
              separatorBuilder: (_, _) => const SizedBox(width: 6),
              itemBuilder: (context, idx) {
                final text = _quickReplies[idx];
                return ActionChip(
                  label: Text(
                    text,
                    style: const TextStyle(fontSize: 11, color: AppTheme.primaryDark),
                  ),
                  backgroundColor: AppTheme.primarySubtle,
                  side: const BorderSide(color: AppTheme.primaryBorder),
                  onPressed: () => _sendMessage(text),
                );
              },
            ),
          ),
          const SizedBox(height: 6),

          // Composer Bar
          Container(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
            decoration: const BoxDecoration(
              color: AppTheme.surface,
              border: Border(top: BorderSide(color: AppTheme.border)),
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _msgCtrl,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendMessage(),
                      style: const TextStyle(fontSize: 13),
                      decoration: const InputDecoration(
                        hintText: 'Tulis pesan...',
                        contentPadding:
                            EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 44,
                    height: 44,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        padding: EdgeInsets.zero,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: _isSending ? null : () => _sendMessage(),
                      child: const Icon(Icons.send_rounded, size: 18),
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
