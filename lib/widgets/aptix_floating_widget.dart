import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../config.dart';
import '../services/gemini_service.dart';
import '../providers/auth_provider.dart';
import 'tactile_glass_widgets.dart';

class AptixFloatingWidget extends StatefulWidget {
  const AptixFloatingWidget({Key? key}) : super(key: key);

  @override
  State<AptixFloatingWidget> createState() => _AptixFloatingWidgetState();
}

class _AptixFloatingWidgetState extends State<AptixFloatingWidget> {
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Positioned(
      bottom: 96, // Sit comfortably above the bottom navigation bar
      right: 20,
      child: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: AppConfig.primaryGradient,
          boxShadow: [
            BoxShadow(
              color: AppConfig.primaryColor.withOpacity(isDark ? 0.3 : 0.45),
              blurRadius: 15,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(9999),
            onTap: () => _openChat(context),
            child: const Center(
              child: Icon(
                Icons.smart_toy_rounded,
                color: Colors.white,
                size: 26,
              ),
            ),
          ),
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
  
  final List<Map<String, dynamic>> _messages = [
    {'role': 'assistant', 'content': 'Hi there! I am Aptix, your Aptitude GO mentor. Ask me any aptitude concepts! 💡'},
  ];
  bool _isSending = false;

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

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
      if (mounted) {
        setState(() {
          _messages.add({'role': 'assistant', 'content': response});
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _messages.add({'role': 'assistant', 'content': 'Connection error. Please try again.'});
        });
      }
    }

    if (mounted) {
      setState(() {
        _isSending = false;
      });
      _scrollToBottom();
    }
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

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
        child: Container(
          height: mediaQuery.size.height * 0.75 + mediaQuery.viewInsets.bottom,
          margin: const EdgeInsets.only(top: 50),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xDE1A1D2B) : const Color(0xEEFFFFFF),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
            border: Border.all(
              color: isDark ? const Color(0x1BFFFFFF) : const Color(0x33FFFFFF),
              width: 1,
            ),
          ),
          padding: EdgeInsets.only(
            bottom: mediaQuery.viewInsets.bottom,
          ),
          child: Column(
            children: [
              // Drag handle & title
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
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
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppConfig.primaryColor.withOpacity(0.1),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.smart_toy_rounded,
                            color: AppConfig.primaryColor,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Aptix AI Mentor',
                              style: GoogleFonts.plusJakartaSans(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: isDark ? AppConfig.textLight : AppConfig.textDark,
                              ),
                            ),
                            Text(
                              'Online | Ask me aptitude concepts!',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 11,
                                color: AppConfig.primaryColor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: Icon(Icons.close, color: isDark ? AppConfig.textLight : AppConfig.textDark),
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
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          gradient: isUser ? AppConfig.primaryGradient : null,
                          color: isUser
                              ? null
                              : (isDark ? const Color(0x40FFFFFF) : const Color(0xFFECEEF4)),
                          borderRadius: BorderRadius.only(
                            topLeft: const Radius.circular(20),
                            topRight: const Radius.circular(20),
                            bottomLeft: Radius.circular(isUser ? 20 : 4),
                            bottomRight: Radius.circular(isUser ? 4 : 20),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.03),
                              blurRadius: 5,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        constraints: BoxConstraints(
                          maxWidth: mediaQuery.size.width * 0.75,
                        ),
                        child: Text(
                          msg['content'] ?? '',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 14,
                            color: isUser ? Colors.white : (isDark ? AppConfig.textLight : AppConfig.textDark),
                            fontWeight: FontWeight.w500,
                            height: 1.4,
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
                    child: CircularProgressIndicator(strokeWidth: 2.5),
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
                      child: Container(
                        decoration: AppConfig.neumorphicRecessedDecoration(isDark: isDark, radius: 9999),
                        child: TextField(
                          controller: _messageController,
                          onSubmitted: (_) => _sendMessage(),
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 14,
                            color: isDark ? AppConfig.textLight : AppConfig.textDark,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Ask Aptix...',
                            hintStyle: GoogleFonts.plusJakartaSans(
                              color: isDark ? Colors.white30 : Colors.black38,
                            ),
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(9999),
                              borderSide: const BorderSide(color: AppConfig.primaryColor, width: 1.5),
                            ),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      decoration: const BoxDecoration(
                        color: AppConfig.primaryColor,
                        shape: BoxShape.circle,
                      ),
                      child: IconButton(
                        onPressed: _sendMessage,
                        icon: const Icon(Icons.send, color: Colors.white, size: 20),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
