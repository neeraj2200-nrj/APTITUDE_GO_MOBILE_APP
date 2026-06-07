import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../config.dart';
import '../../providers/chat_provider.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/tactile_glass_widgets.dart';

class ChatDetailScreen extends StatefulWidget {
  final int conversationId;
  final String otherUsername;

  const ChatDetailScreen({
    Key? key,
    required this.conversationId,
    required this.otherUsername,
  }) : super(key: key);

  @override
  State<ChatDetailScreen> createState() => _ChatDetailScreenState();
}

class _ChatDetailScreenState extends State<ChatDetailScreen> {
  final TextEditingController _msgController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  Timer? _pollingTimer;

  @override
  void initState() {
    super.initState();
    final chat = Provider.of<ChatProvider>(context, listen: false);
    chat.fetchMessages(widget.conversationId).then((_) => _scrollToBottom());
    
    // Auto-poll messages every 4 seconds for a direct feel
    _pollingTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      chat.fetchMessages(widget.conversationId);
    });
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    _msgController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _sendMessage() async {
    final text = _msgController.text.trim();
    if (text.isEmpty) return;

    _msgController.clear();
    final ok = await Provider.of<ChatProvider>(context, listen: false).sendMessage(widget.conversationId, text);
    if (ok) {
      _scrollToBottom();
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final isCompany = auth.currentUser?.isCompany ?? false;
    
    return EtherealBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          leading: IconButton(
            icon: Icon(Icons.arrow_back_ios, color: isDark ? AppConfig.textLight : AppConfig.textDark),
            onPressed: () => Navigator.pop(context),
          ),
          title: Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: AppConfig.primaryColor.withOpacity(0.1),
                child: Text(
                  widget.otherUsername[0].toUpperCase(), 
                  style: GoogleFonts.plusJakartaSans(
                    color: AppConfig.primaryColor, 
                    fontSize: 14, 
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                widget.otherUsername, 
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.bold,
                  color: isDark ? AppConfig.textLight : AppConfig.textDark,
                ),
              ),
            ],
          ),
          backgroundColor: Colors.transparent,
          elevation: 0,
        ),
        body: Column(
          children: [
            Expanded(
              child: Consumer<ChatProvider>(
                builder: (context, provider, child) {
                  return ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                    itemCount: provider.messages.length,
                    itemBuilder: (context, index) {
                      final msg = provider.messages[index];
                      final isMe = msg['is_me'] ?? false;
                      final isRecruiterMsg = (isMe && isCompany) || (!isMe && !isCompany);

                      final bubbleColor = isRecruiterMsg
                          ? (isDark ? AppConfig.primaryColor.withOpacity(0.25) : AppConfig.primaryColor.withOpacity(0.12))
                          : (isDark ? AppConfig.secondaryColor.withOpacity(0.25) : AppConfig.secondaryColor.withOpacity(0.12));

                      final borderColor = isRecruiterMsg
                          ? AppConfig.primaryColor.withOpacity(isDark ? 0.4 : 0.2)
                          : AppConfig.secondaryColor.withOpacity(isDark ? 0.4 : 0.2);

                      return Align(
                        alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.symmetric(vertical: 6),
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.of(context).size.width * 0.75,
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.only(
                              topLeft: const Radius.circular(20),
                              topRight: const Radius.circular(20),
                              bottomLeft: Radius.circular(isMe ? 20 : 4),
                              bottomRight: Radius.circular(isMe ? 4 : 20),
                            ),
                            child: BackdropFilter(
                              filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                decoration: BoxDecoration(
                                  color: bubbleColor,
                                  borderRadius: BorderRadius.only(
                                    topLeft: const Radius.circular(20),
                                    topRight: const Radius.circular(20),
                                    bottomLeft: Radius.circular(isMe ? 20 : 4),
                                    bottomRight: Radius.circular(isMe ? 4 : 20),
                                  ),
                                  border: Border.all(
                                    color: borderColor,
                                    width: 1,
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      msg['content'] ?? '',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 14,
                                        color: isDark ? AppConfig.textLight : AppConfig.textDark,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      msg['timestamp'] ?? '',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 9,
                                        color: isDark ? AppConfig.textLight.withOpacity(0.5) : AppConfig.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            
            // Floating Glass message input field
            Container(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              color: Colors.transparent,
              child: GlassCard(
                radius: 9999,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(left: 12.0),
                        child: TextField(
                          controller: _msgController,
                          onSubmitted: (_) => _sendMessage(),
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 14,
                            color: isDark ? AppConfig.textLight : AppConfig.textDark,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Type a message...',
                            hintStyle: GoogleFonts.plusJakartaSans(
                              color: isDark ? Colors.white30 : Colors.black38,
                              fontSize: 14,
                            ),
                            border: InputBorder.none,
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: _sendMessage,
                      icon: const Icon(Icons.send_rounded, color: AppConfig.primaryColor),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
