import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config.dart';
import '../../providers/chat_provider.dart';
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
            return const Center(child: CircularProgressIndicator());
          }

          return Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Direct Messages',
                    style: TextStyle(fontFamily: 'Outfit', fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  
                  Expanded(
                    child: provider.conversations.isEmpty
                        ? const Center(child: Text('No active conversations yet.', style: TextStyle(color: AppConfig.textMuted)))
                        : ListView.builder(
                            itemCount: provider.conversations.length,
                            itemBuilder: (context, index) {
                              final conv = provider.conversations[index];
                              final otherUser = conv['other_user'] ?? {};
                              final lastMsg = conv['last_message'] ?? {};
                              
                              final hasUnread = lastMsg['is_read'] == false && lastMsg['sender'] != otherUser['username'];

                              return Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                decoration: AppConfig.glassmorphicBox(isDark: isDark, radius: 14),
                                child: ListTile(
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                  leading: CircleAvatar(
                                    backgroundColor: AppConfig.primaryColor,
                                    backgroundImage: otherUser['avatar_url'] != null ? NetworkImage(otherUser['avatar_url']) : null,
                                    child: otherUser['avatar_url'] == null
                                        ? Text(otherUser['username']?[0]?.toUpperCase() ?? 'U', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))
                                        : null,
                                  ),
                                  title: Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        otherUser['username'] ?? '',
                                        style: TextStyle(
                                          fontWeight: hasUnread ? FontWeight.bold : FontWeight.normal,
                                        ),
                                      ),
                                      if (lastMsg['timestamp'] != null)
                                        Text(
                                          lastMsg['timestamp'],
                                          style: const TextStyle(fontSize: 10, color: AppConfig.textMuted),
                                        ),
                                    ],
                                  ),
                                  subtitle: Padding(
                                    padding: const EdgeInsets.only(top: 4.0),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            lastMsg['content'] ?? 'Start chatting!',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: hasUnread ? AppConfig.primaryColor : AppConfig.textMuted,
                                              fontWeight: hasUnread ? FontWeight.bold : FontWeight.normal,
                                            ),
                                          ),
                                        ),
                                        if (hasUnread)
                                          Container(
                                            width: 10,
                                            height: 10,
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
