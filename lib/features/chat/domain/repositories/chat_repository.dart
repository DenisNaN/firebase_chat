import 'package:chat_with_firebase/features/chat/domain/entities/chat_entity.dart';

import '../entities/message.dart';

abstract class ChatRepository {
  Stream<List<MessageEntity>> getMessagesStream(String chatId);
  Stream<List<ChatEntity>> getChatsStream(String userId);
  Future<void> deleteChat(String chatId);
  Future<void> hideChatForUser({required String chatId, required String userId});
  Future<void> sendMessage(String chatId, MessageEntity message);
  Future<void> sendTypingStatus(String chatId, String userId, bool isTyping);
  Stream<bool> getTypingStatus(String chatId, String otherUserId);
  Future<String> createGroupChat({
    required String groupName,
    required List<String> memberUserIds,
    String? groupAvatarUrl,
  });
  Future<ChatEntity?> getChatById(String chatId);
  Future<void> togglePinChat(String chatId, bool isPinned);
  Stream<List<String>> getPinnedChatIdsStream(String userId);
}