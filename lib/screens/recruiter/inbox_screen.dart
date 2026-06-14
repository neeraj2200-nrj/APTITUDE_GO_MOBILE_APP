import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../config.dart';
import '../../providers/chat_provider.dart';
import '../../widgets/tactile_glass_widgets.dart';
import 'chat_detail_screen.dart';

class InboxScreen extends StatefulWidget {
  const InboxScreen({Key? key}) : super(key: key);

  @override
  State<InboxScreen> createState() => _InboxScreenState();
}

class _InboxScreenState extends State<InboxScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<ChatProvider>(context, listen: false).fetchInbox();
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return RefreshIndicator(
      onRefresh: () => Provider.of<ChatProvider>(context, listen: false).fetchInbox(),
      child: Consumer<ChatProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading && provider.conversations.isEmpty) {
            return const Center(child: CircularProgressIndicator(color: AppConfig.primaryColor));
          }

          return Scaffold(
            backgroundColor: Colors.transparent,
            body: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 10),
                  Text(
                    'Direct Messages',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: isDark ? AppConfig.textLight : AppConfig.textDark,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  Expanded(
                    child: provider.conversations.isEmpty
                        ? Center(
                            child: Text(
                              'No active conversations yet.',
                              style: GoogleFonts.plusJakartaSans(
                                color: AppConfig.textMuted,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          )
                        : ListView.builder(
                            itemCount: provider.conversations.length,
                            padding: const EdgeInsets.only(bottom: 100),
                            itemBuilder: (context, index) {
                              final conv = provider.conversations[index];
                              final otherUser = conv['other_user'] ?? {};
                              final lastMsg = conv['last_message'] ?? {};
                              
                              final hasUnread = lastMsg['is_read'] == false && lastMsg['sender'] != otherUser['username'];

                              return GlassCard(
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.all(4),
                                radius: 30,
                                child: ListTile(
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                  leading: CircleAvatar(
                                    backgroundColor: AppConfig.primaryColor.withOpacity(0.1),
                                    backgroundImage: otherUser['avatar_url'] != null ? NetworkImage(otherUser['avatar_url']) : null,
                                    child: otherUser['avatar_url'] == null
                                        ? Text(
                                            otherUser['username']?[0]?.toUpperCase() ?? 'U',
                                            style: GoogleFonts.plusJakartaSans(
                                              color: AppConfig.primaryColor,
                                              fontWeight: FontWeight.w800,
                                              fontSize: 16,
                                            ),
                                          )
                                        : null,
                                  ),
                                  title: Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        otherUser['username'] ?? '',
                                        style: GoogleFonts.plusJakartaSans(
                                          fontWeight: hasUnread ? FontWeight.w800 : FontWeight.bold,
                                          color: isDark ? AppConfig.textLight : AppConfig.textDark,
                                          fontSize: 15,
                                        ),
                                      ),
                                      if (lastMsg['timestamp'] != null)
                                        Text(
                                          lastMsg['timestamp'],
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 10,
                                            color: AppConfig.textMuted,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                    ],
                                  ),
                                  subtitle: Padding(
                                    padding: const EdgeInsets.only(top: 6.0),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            lastMsg['content'] ?? 'Start chatting!',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: GoogleFonts.plusJakartaSans(
                                              fontSize: 12,
                                              color: hasUnread ? AppConfig.primaryColor : AppConfig.textMuted,
                                              fontWeight: hasUnread ? FontWeight.bold : FontWeight.w500,
                                            ),
                                          ),
                                        ),
                                        if (hasUnread)
                                          Container(
                                            width: 8,
                                            height: 8,
                                            decoration: const BoxDecoration(
                                              color: AppConfig.primaryColor,
                                              shape: BoxShape.circle,
                                            ),
                                          )
                                      ],
                                    ),
                                  ),
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => ChatDetailScreen(
                                          conversationId: conv['id'],
                                          otherUsername: otherUser['username'],
                                        ),
                                      ),
                                    ).then((_) {
                                      // Reload inbox on pop
                                      provider.fetchInbox();
                                    });
                                  },
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
