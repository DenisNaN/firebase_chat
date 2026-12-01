import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/chat_entity.dart';
import 'message_model.dart';

class ChatModel extends ChatEntity {
  const ChatModel({
    required super.id,
    required super.peerId,
    required super.peerName,
    required super.peerAvatar,
    super.lastMessage,
    super.unreadCount,
    super.isGroup,
    super.groupName,
    super.groupAvatar,
    required super.participants,
    super.isPinned,
    required super.updatedAt,
  });

  factory ChatModel.fromFirestore(DocumentSnapshot doc, String currentUserId) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};

    final List<String> participants = List<String>.from(data['participants'] ?? []);
    final String peerId = participants.firstWhere(
          (id) => id != currentUserId,
      orElse: () => '',
    );

    // Метаданные пользователей в документе чата: participantsData = { "uid": { "name": "...", "avatar": "..." } }
    final Map<String, dynamic> participantsData =
        (data['participantsData'] as Map<String, dynamic>?) ?? {};
    final Map<String, dynamic> peerData =
        (participantsData[peerId] as Map<String, dynamic>?) ?? {};

    // Количество непрочитанных для текущего пользователя: unreadCounts = { "uid": 2 }
    final Map<String, dynamic> unreadCounts =
        (data['unreadCounts'] as Map<String, dynamic>?) ?? {};
    final int unread = (unreadCounts[currentUserId] as num?)?.toInt() ?? 0;

    // Закреплённые чаты: pinnedBy = ["uid1", ...]
    final List<dynamic> pinnedBy = data['pinnedBy'] ?? [];
    final bool isPinned = pinnedBy.contains(currentUserId);

    final isGroup = data['isGroup'];
    String? groupName;
    String? groupAvatar;
    if(isGroup){
      groupName = data['groupName'];
      groupAvatar = data['groupAvatar'];
    }

    return ChatModel(
      id: doc.id,
      peerId: peerId,
      peerName: peerData['name'] ?? 'Пользователь',
      peerAvatar: peerData['avatar'] ?? '',
      unreadCount: unread,
      isGroup: isGroup,
      groupName: groupName,
      groupAvatar: groupAvatar,
      participants: participants,
      isPinned: isPinned,
      lastMessage: data['lastMessage'] != null
          ? MessageModel.fromFirestoreLastMessage(doc as DocumentSnapshot<Map<String, dynamic>>)
          : null,
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}