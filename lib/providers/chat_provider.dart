import 'package:flutter/material.dart';
import '../services/local_db.dart';

class ChatProvider extends ChangeNotifier {
  final LocalDatabase _db = LocalDatabase();
  
  List<dynamic> _conversations = [];
  List<dynamic> _messages = [];
  bool _isLoading = false;
  String? _errorMessage;

  List<dynamic> get conversations => _conversations;
  List<dynamic> get messages => _messages;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> fetchInbox() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final currentUsername = _db.authBox.get('current_username');
      if (currentUsername == null) {
        _errorMessage = 'User not authenticated';
        _isLoading = false;
        notifyListeners();
        return;
      }

      final conversationsBox = _db.conversationsBox;
      final messagesBox = _db.messagesBox;
      final usersBox = _db.usersBox;
      final List<dynamic> localConversations = [];

      for (var key in conversationsBox.keys) {
        final Map<dynamic, dynamic>? convRecord = conversationsBox.get(key);
        if (convRecord != null) {
          final List<dynamic> participants = convRecord['participants'] as List? ?? [];
          if (participants.contains(currentUsername)) {
            // Find the other participant
            final otherUsername = participants.firstWhere((p) => p != currentUsername, orElse: () => null);
            if (otherUsername == null) continue;

            final Map<dynamic, dynamic>? otherUserRecord = usersBox.get(otherUsername);
            if (otherUserRecord == null) continue;

            // Find last message
            final int conversationId = int.tryParse(convRecord['id'].toString()) ?? 0;
            final List<Map<String, dynamic>> threadMessages = [];

            for (var mKey in messagesBox.keys) {
              final Map<dynamic, dynamic>? msg = messagesBox.get(mKey);
              if (msg != null && msg['conversation_id'] == conversationId) {
                threadMessages.add(Map<String, dynamic>.from(msg));
              }
            }

            // Sort messages to get the last one
            threadMessages.sort((a, b) => (a['timestamp'] ?? '').compareTo(b['timestamp'] ?? ''));
            
            Map<String, dynamic>? lastMessagePayload;
            if (threadMessages.isNotEmpty) {
              final lastMsg = threadMessages.last;
              lastMessagePayload = {
                'content': lastMsg['content'],
                'timestamp': _formatTime(lastMsg['timestamp'] ?? ''),
                'is_read': lastMsg['is_read'] == true,
                'sender': lastMsg['sender'],
              };
            }

            localConversations.add({
              'id': conversationId,
              'other_user': {
                'id': otherUserRecord['id'],
                'username': otherUserRecord['username'],
                'avatar_url': otherUserRecord['avatar_url'],
                'is_company': otherUserRecord['is_company'] == true,
                'level': otherUserRecord['level'] ?? 1,
              },
              'last_message': lastMessagePayload,
              'updated_at': convRecord['updated_at'],
            });
          }
        }
      }

      // Sort conversations by updated_at descending
      localConversations.sort((a, b) => (b['updated_at'] ?? '').compareTo(a['updated_at'] ?? ''));

      _conversations = localConversations;
    } catch (e) {
      _errorMessage = 'Inbox load error: $e';
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> fetchMessages(int conversationId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final currentUsername = _db.authBox.get('current_username');
      if (currentUsername == null) {
        _errorMessage = 'User not authenticated';
        _isLoading = false;
        notifyListeners();
        return;
      }

      final messagesBox = _db.messagesBox;
      final List<dynamic> localMessages = [];

      for (var key in messagesBox.keys) {
        final Map<dynamic, dynamic>? msg = messagesBox.get(key);
        if (msg != null && msg['conversation_id'] == conversationId) {
          final String sender = msg['sender'].toString();
          
          // Mark as read locally if received from other person
          if (sender != currentUsername && msg['is_read'] != true) {
            final Map<String, dynamic> updatedMsg = Map<String, dynamic>.from(msg);
            updatedMsg['is_read'] = true;
            await messagesBox.put(key, updatedMsg);
          }

          localMessages.add({
            'id': msg['id'],
            'sender': sender,
            'content': msg['content'],
            'timestamp': _formatTime(msg['timestamp'] ?? ''),
            'is_read': msg['is_read'] == true,
            'is_me': sender == currentUsername,
          });
        }
      }

      // Sort by timestamp
      localMessages.sort((a, b) => (a['id'] ?? 0).compareTo(b['id'] ?? 0));

      _messages = localMessages;
    } catch (e) {
      _errorMessage = 'Failed to load message thread: $e';
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<bool> sendMessage(int conversationId, String content) async {
    try {
      final currentUsername = _db.authBox.get('current_username');
      if (currentUsername == null) return false;

      final messagesBox = _db.messagesBox;
      final conversationsBox = _db.conversationsBox;
      
      final int msgId = DateTime.now().millisecondsSinceEpoch;
      final String timestamp = DateTime.now().toIso8601String();

      final Map<String, dynamic> msgPayload = {
        'id': msgId,
        'conversation_id': conversationId,
        'sender': currentUsername,
        'content': content.trim(),
        'timestamp': timestamp,
        'is_read': false,
      };

      await messagesBox.put(msgId.toString(), msgPayload);

      // Update conversation timestamp
      final Map<dynamic, dynamic>? convRecord = conversationsBox.get(conversationId) ?? conversationsBox.get(conversationId.toString());
      if (convRecord != null) {
        final Map<String, dynamic> updatedConv = Map<String, dynamic>.from(convRecord);
        updatedConv['updated_at'] = timestamp;
        dynamic actualKey = conversationId;
        if (!conversationsBox.containsKey(conversationId) && conversationsBox.containsKey(conversationId.toString())) {
          actualKey = conversationId.toString();
        }
        await conversationsBox.put(actualKey, updatedConv);
      }

      // Refresh local message list
      _messages.add({
        'id': msgId,
        'sender': currentUsername,
        'content': content.trim(),
        'timestamp': _formatTime(timestamp),
        'is_read': false,
        'is_me': true,
      });

      notifyListeners();
      return true;
    } catch (e) {
      print('Error sending local message: $e');
      return false;
    }
  }

  Future<int?> startChat(String username) async {
    try {
      final currentUsername = _db.authBox.get('current_username');
      if (currentUsername == null || currentUsername == username) return null;

      final conversationsBox = _db.conversationsBox;
      
      // Check if conversation already exists
      for (var key in conversationsBox.keys) {
        final Map<dynamic, dynamic>? record = conversationsBox.get(key);
        if (record != null) {
          final List<dynamic> participants = record['participants'] as List? ?? [];
          if (participants.contains(currentUsername) && participants.contains(username)) {
            return int.tryParse(record['id'].toString());
          }
        }
      }

      // Create new conversation
      final int newConvId = DateTime.now().millisecondsSinceEpoch;
      await conversationsBox.put(newConvId.toString(), {
        'id': newConvId,
        'participants': [currentUsername, username],
        'updated_at': DateTime.now().toIso8601String(),
      });

      return newConvId;
    } catch (e) {
      print('Error starting chat locally: $e');
    }
    return null;
  }

  String _formatTime(String isoString) {
    if (isoString.length >= 16) {
      // Return HH:MM format
      return isoString.substring(11, 16);
    }
    return '12:00';
  }
}
