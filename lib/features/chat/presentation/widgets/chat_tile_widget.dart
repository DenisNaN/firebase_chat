import 'package:chat_with_firebase/core/di/init_dependencies.dart';
import 'package:chat_with_firebase/features/chat/data/datasources/presence_datasource.dart';
import 'package:chat_with_firebase/features/chat/domain/entities/chat_entity.dart';
import 'package:chat_with_firebase/features/chat/domain/entities/user_presence.dart';
import 'package:chat_with_firebase/features/chat/domain/repositories/chat_repository.dart';
import 'package:chat_with_firebase/features/chat/presentation/widgets/heart_pin_button.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';

class ChatTileWidget extends StatelessWidget {
  final ChatEntity chat;
  final VoidCallback onTap;
  final bool isPinned;

  const ChatTileWidget({
    super.key,
    required this.chat,
    required this.onTap,
    required this.isPinned,
  });

  String _formatTime(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      final hours = date.hour.toString().padLeft(2, '0');
      final minutes = date.minute.toString().padLeft(2, '0');
      return '$hours:$minutes';
    } else if (difference.inDays < 7) {
      const weekdays = ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'];
      return weekdays[date.weekday - 1];
    } else {
      return '${date.day}.${date.month.toString().padLeft(2, '0')}';
    }
  }

  String getUrlAvatar() {
    final isGroup = chat.isGroup;
    if (!isGroup) return chat.peerAvatar;
    return chat.groupAvatar ?? '';
  }

  String getName() {
    final isGroup = chat.isGroup;
    if (!isGroup) return chat.peerName;
    return chat.groupName ?? '';
  }

  @override
  Widget build(BuildContext context) {
    final urlAvatar = getUrlAvatar();
    final name = getName();
    return ListTile(
      onTap: onTap,
      leading: StreamBuilder<UserPresence>(
        stream: PresenceDataSource(database: getIt.get<FirebaseDatabase>())
            .getUserPresenceStream(chat.peerId),
        builder: (context, snapshot) {
          var connectionStatus = false;
          if (snapshot.data?.isOnline ?? false) connectionStatus = true;
          return Stack(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundImage: urlAvatar.isNotEmpty
                    ? NetworkImage(urlAvatar)
                    : null,
                child: urlAvatar.isEmpty
                    ? Text(
                        name.isNotEmpty ? chat.peerName[0].toUpperCase() : '?',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      )
                    : null,
              ),
              if (connectionStatus)
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    width: 13,
                    height: 13,
                    decoration: BoxDecoration(
                      color: const Color(0xFF34C759),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Theme.of(context).scaffoldBackgroundColor,
                        width: 2,
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
      title: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight: isPinned ? FontWeight.bold : FontWeight.w600,
                fontSize: 16,
              ),
            ),
          ),
          Text(
            _formatTime(chat.updatedAt),
            style: TextStyle(
              fontSize: 12,
              color: chat.unreadCount > 0
                  ? const Color(0xFF007AFF)
                  : Colors.grey,
              fontWeight: chat.unreadCount > 0
                  ? FontWeight.w600
                  : FontWeight.normal,
            ),
          ),
          HeartPinButton(
            isPinned: isPinned,
            onToggle: (newStatus) {
              getIt<ChatRepository>().togglePinChat(chat.id, newStatus);
            },
          ),
        ],
      ),
      subtitle: Row(
        children: [
          Expanded(
            child: Text(
              chat.lastMessage?.text ?? "Сообщений нет",
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14,
                color: chat.unreadCount > 0
                    ? Theme.of(context).textTheme.bodyLarge?.color
                    : Colors.grey[600],
              ),
            ),
          ),
          if (chat.unreadCount > 0)
            Container(
              margin: const EdgeInsets.only(left: 8),
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFF007AFF),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                chat.unreadCount > 99 ? '99+' : '${chat.unreadCount}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
