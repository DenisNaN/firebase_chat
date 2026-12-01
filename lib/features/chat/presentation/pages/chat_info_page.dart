import 'package:chat_with_firebase/core/network/network_cubit.dart';
import 'package:chat_with_firebase/features/chat/presentation/widgets/offline_banner.dart';
import 'package:chat_with_firebase/features/chat/presentation/widgets/user_presence_subtitle.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class ChatInfoPage extends StatelessWidget {
  final String chatId;

  const ChatInfoPage({super.key, required this.chatId});

  // Логика очистки истории чата
  Future<void> _clearChatHistory(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Очистить историю?'),
        content: const Text(
          'Все сообщения в этом чате будут удалены без возможности восстановления.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: const Text('Очистить'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(child: CircularProgressIndicator()),
      );

      final firestore = FirebaseFirestore.instance;
      final messagesRef = firestore
          .collection('chats')
          .doc(chatId)
          .collection('messages');

      // Получаем все сообщения
      final snapshot = await messagesRef.get();

      // Удаляем пачками через WriteBatch (лимит Firestore — до 500 операций в одном batch)
      if (snapshot.docs.isNotEmpty) {
        final batch = firestore.batch();
        for (final doc in snapshot.docs) {
          batch.delete(doc.reference);
        }
        await batch.commit();
      }

      // Обнуляем последнее сообщение в самом документе чата
      await firestore.collection('chats').doc(chatId).update({
        'lastMessage': null,
        'lastMessageText': null,
        'lastMessageTime': null,
        'unreadCounts': {},
      });

      if (context.mounted) {
        Navigator.of(context).pop(); // закрываем индикатор загрузки
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('История сообщений очищена')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ошибка при очистке чата: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  String _pluralParticipants(int count) {
    if (count % 10 == 1 && count % 100 != 11) {
      return '$count участник';
    } else if (count % 10 >= 2 && count % 10 <= 4 && (count % 100 < 10 || count % 100 >= 20)) {
      return '$count участника';
    } else {
      return '$count участников';
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Информация'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('chats')
            .doc(chatId)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Ошибка загрузки: ${snapshot.error}'));
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(child: Text('Чат не найден'));
          }

          final data = snapshot.data!.data() ?? {};
          final participants = List<String>.from(data['participants'] ?? []);
          final participantsData =
              (data['participantsData'] as Map<String, dynamic>?) ?? {};

          final bool isGroup =
              (data['isGroup'] as bool?) ?? (participants.length > 2);

          String title;
          String? subtitle;
          String avatarUrl = '';
          bool isPeerOnline = false;
          final peerId = participants.firstWhere(
                (id) => id != currentUserId,
            orElse: () => participants.isNotEmpty ? participants.first : '',
          );

          if (isGroup) {
            title = data['groupName'] ?? data['title'] ?? 'Групповой чат';
            subtitle = _pluralParticipants(participants.length);
            avatarUrl = data['groupAvatar'] ?? data['avatarUrl'] ?? '';
          } else {
            // Личный чат: находим собеседника (того, чей ID != currentUserId)

            final peerInfo =
                (participantsData[peerId] as Map<String, dynamic>?) ?? {};
            title = peerInfo['name'] ??
                peerInfo['displayName'] ??
                data['peerName'] ??
                'Собеседник';
            avatarUrl = peerInfo['avatar'] ??
                peerInfo['photoUrl'] ??
                data['peerAvatar'] ??
                '';
          }

          final initialLetter =
          title.trim().isNotEmpty ? title.trim()[0].toUpperCase() : '?';

          final isOffline =
              context.watch<NetworkCubit>().state == NetworkStatus.disconnected;

          return ListView(
            children: [
              OfflineBanner(),
              const SizedBox(height: 24),

              // Аватар
              Center(
                child: Stack(
                  children: [
                    CircleAvatar(
                      radius: 54,
                      backgroundColor: const Color(0xFF007AFF),
                      backgroundImage: avatarUrl.isNotEmpty
                          ? NetworkImage(avatarUrl)
                          : null,
                      child: avatarUrl.isEmpty
                          ? (isGroup
                          ? const Icon(Icons.group, size: 48, color: Colors.white)
                          : Text(
                        initialLetter,
                        style: const TextStyle(
                          fontSize: 42,
                          color: Colors.white,
                        ),
                      ))
                          : null,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Имя / Название
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text(
                    title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),

              // Подзаголовок (Статус / Участники)
              Center(
                child: isGroup ?
                Text(
                  subtitle ?? 'Групповой чат',
                  style: TextStyle(
                    fontSize: 14,
                    color: isPeerOnline || isGroup ? Colors.green : Colors.grey,
                    fontWeight: FontWeight.w500,
                  ),
                ) : UserPresenceSubtitle(peerId: peerId),
              ),
              const SizedBox(height: 24),

              // Быстрые действия
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _ActionButton(
                    icon: Icons.call,
                    label: 'Звонок',
                    onTap: () {},
                  ),
                  _ActionButton(
                    icon: Icons.videocam,
                    label: 'Видео',
                    onTap: () {},
                  ),
                  _ActionButton(
                    icon: Icons.volume_off,
                    label: 'Без звука',
                    onTap: () {},
                  ),
                  _ActionButton(
                    icon: Icons.search,
                    label: 'Поиск',
                    onTap: () {},
                  ),
                ],
              ),

              const SizedBox(height: 20),
              const Divider(),

              // Если группа — блок списка участников
              if (isGroup) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16.0,
                    vertical: 8.0,
                  ),
                  child: Text(
                    'УЧАСТНИКИ (${participants.length})',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey[600],
                    ),
                  ),
                ),
                ...participants.map((uid) {
                  final uData = (participantsData[uid] as Map<String, dynamic>?) ?? {};
                  final name = uid == currentUserId
                      ? 'Вы'
                      : (uData['name'] ?? 'Участник');
                  final pAvatar = uData['avatar'] ?? '';

                  return ListTile(
                    leading: CircleAvatar(
                      backgroundImage:
                      pAvatar.isNotEmpty ? NetworkImage(pAvatar) : null,
                      child: pAvatar.isEmpty
                          ? Text(name.isNotEmpty ? name[0].toUpperCase() : '?')
                          : null,
                    ),
                    title: Text(name),
                    subtitle: UserPresenceSubtitle(peerId: uid),
                  );
                }),
                const Divider(),
              ],

              // Медиа и настройки
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('Медиа, файлы и ссылки'),
                trailing: const Icon(Icons.chevron_right, color: Colors.grey),
                onTap: () {},
              ),
              ListTile(
                leading: const Icon(Icons.notifications_outlined),
                title: const Text('Уведомления'),
                trailing: Switch(value: true, onChanged: (_) {}),
              ),
              ListTile(
                leading: const Icon(Icons.lock_outline),
                title: const Text('Сквозное шифрование'),
                subtitle: const Text('Сообщения защищены ключами устройства'),
                onTap: () {},
              ),

              const Divider(),

              if (!isGroup)
                ListTile(
                  leading: const Icon(Icons.block, color: Colors.redAccent),
                  title: const Text(
                    'Заблокировать контакт',
                    style: TextStyle(color: Colors.redAccent),
                  ),
                  onTap: () {},
                ),

              // Кнопка очистки истории
              ListTile(
                leading: Icon(
                    Icons.delete_outline,
                    color: isOffline ? Colors.grey : Colors.redAccent
                ),
                title: Text(
                  'Очистить историю чата',
                  style: TextStyle(
                      color: isOffline ? Colors.grey : Colors.redAccent
                  ),
                ),
                onTap: isOffline ? null : () => _clearChatHistory(context),
              ),
              const SizedBox(height: 24),
            ],
          );
        },
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
        child: Column(
          children: [
            CircleAvatar(
              backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
              child: Icon(icon, color: Theme.of(context).colorScheme.primary),
            ),
            const SizedBox(height: 6),
            Text(label, style: const TextStyle(fontSize: 12)),
          ],
        ),
      ),
    );
  }
}