import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config.dart';
import '../services/gemini_service.dart';
import '../providers/auth_provider.dart';

class AptixFloatingWidget extends StatefulWidget {
  const AptixFloatingWidget({Key? key}) : super(key: key);

  @override
  State<AptixFloatingWidget> createState() => _AptixFloatingWidgetState();
}

class _AptixFloatingWidgetState extends State<AptixFloatingWidget> {
  @override
  Widget build(BuildContext context) {
    return Positioned(
      bottom: 20,
      right: 20,
      child: FloatingActionButton(
        onPressed: () => _openChat(context),
        backgroundColor: AppConfig.primaryColor,
        child: const Text(
          '🤖',
          style: TextStyle(fontSize: 24),
        ),
      ),
    );
  }

  void _openChat(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const AptixChatSheet(),
    );
  }
}

class AptixChatSheet extends StatefulWidget {
  const AptixChatSheet({Key? key}) : super(key: key);

  @override
  State<AptixChatSheet> createState() => _AptixChatSheetState();
}

class _AptixChatSheetState extends State<AptixChatSheet> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final GeminiService _geminiService = GeminiService();
  
  List<Map<String, dynamic>> _messages = [
    {'role': 'assistant', 'content': 'Hi there! I am Aptix, your Aptitude GO mentor. Ask me any aptitude concepts! 💡'},
  ];
  bool _isSending = false;

  void _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _isSending) return;

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final user = authProvider.currentUser;
    final Map<String, dynamic> userStats = user != null ? user.toJson() : {};

    setState(() {
      _messages.add({'role': 'user', 'content': text});
      _messageController.clear();
      _isSending = true;
    });
    
    _scrollToBottom();

    final List<Map<String, String>> history = _messages
        .take(_messages.length - 1)
        .map<Map<String, String>>((m) => {
              'role': m['role'].toString(),
              'content': m['content'].toString(),
            })
        .toList();

    try {
      final response = await _geminiService.askAptix(text, userStats, history);
      setState(() {
        _messages.add({'role': 'assistant', 'content': response});
      });
    } catch (e) {
      setState(() {
        _messages.add({'role': 'assistant', 'content': 'Connection error. Please try again.'});
      });
    }

    setState(() {
      _isSending = false;
    });
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      height: mediaQuery.size.height * 0.7 + mediaQuery.viewInsets.bottom,
      margin: const EdgeInsets.only(top: 50),
      decoration: BoxDecoration(
        color: isDark ? AppConfig.bgDark : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        bottom: mediaQuery.viewInsets.bottom,
      ),
      child: Column(
        children: [
          // Drag handle & title
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: isDark ? const Color(0x1AFFFFFF) : const Color(0x1A000000),
                ),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Text('🤖', style: TextStyle(fontSize: 24)),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Aptix',
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                        Text(
                          'AI Mentor',
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark ? AppConfig.textMuted : Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          // Chat logs
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final msg = _messages[index];
                final isUser = msg['role'] == 'user';
                
                return Align(
                  alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 6),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: isUser
                          ? AppConfig.primaryColor
                          : (isDark ? AppConfig.cardDark : const Color(0xFFF1F5F9)),
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(16),
                        topRight: const Radius.circular(16),
                        bottomLeft: Radius.circular(isUser ? 16 : 4),
                        bottomRight: Radius.circular(isUser ? 4 : 16),
                      ),
                    ),
                    constraints: BoxConstraints(
                      maxWidth: mediaQuery.size.width * 0.75,
                    ),
                    child: Text(
                      msg['content'] ?? '',
                      style: TextStyle(
                        fontSize: 14,
                        color: isUser ? Colors.white : (isDark ? AppConfig.textLight : AppConfig.textDark),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          // Loading spinner
          if (_isSending)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8.0),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          // Message field
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(
                  color: isDark ? const Color(0x1AFFFFFF) : const Color(0x1A000000),
                ),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    onSubmitted: (_) => _sendMessage(),
                    decoration: InputDecoration(
                      hintText: 'Ask Aptix...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: isDark ? AppConfig.cardDark : const Color(0xFFF1F5F9),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: _sendMessage,
                  icon: const Icon(Icons.send, color: AppConfig.primaryColor),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
