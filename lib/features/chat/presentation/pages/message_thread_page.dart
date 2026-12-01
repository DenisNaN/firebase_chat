import 'package:chat_with_firebase/core/di/init_dependencies.dart';
import 'package:chat_with_firebase/features/chat/presentation/bloc/thread/message_thread_event.dart';
import 'package:chat_with_firebase/features/chat/presentation/bloc/thread/message_thread_state.dart';
import 'package:chat_with_firebase/features/chat/presentation/widgets/group_presence_subtitle.dart';
import 'package:chat_with_firebase/features/chat/presentation/widgets/message_input_widget.dart';
import 'package:chat_with_firebase/features/chat/presentation/widgets/offline_banner.dart';
import 'package:chat_with_firebase/features/chat/presentation/widgets/online_badge_avatar.dart';
import 'package:chat_with_firebase/features/chat/presentation/widgets/user_presence_subtitle.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../bloc/thread/message_thread_bloc.dart';
import '../widgets/message_bubble.dart';

class MessageThreadPage extends StatefulWidget {
  final String chatId;
  final String currentUserId;
  final String peerId;
  final String peerName;
  final String peerAvatar;
  final bool isGroup;
  final String? groupName;
  final String? groupAvatar;
  final List<String> participants;

  const MessageThreadPage({
    super.key,
    required this.chatId,
    required this.currentUserId,
    required this.peerId,
    required this.peerName,
    required this.peerAvatar,
    required this.isGroup,
    this.groupName,
    this.groupAvatar,
    required this.participants,
  });

  @override
  State<MessageThreadPage> createState() => _MessageThreadPageState();
}

class _MessageThreadPageState extends State<MessageThreadPage>
    with WidgetsBindingObserver {
  late final DatabaseReference _activeChatRef;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _activeChatRef = getIt.get<FirebaseDatabase>().ref(
      'status/${widget.currentUserId}/activeChatId',
    );

    _setActiveChat();

    context.read<MessageThreadBloc>().add(
      SubscribeToMessages(widget.chatId, widget.peerId, widget.currentUserId),
    );
  }

  void _setActiveChat() {
    // 1. Устанавливаем строковое значение chatId
    _activeChatRef.set(widget.chatId);

    // 2. Гарантируем очистку при внезапном разрыве связи / закрытии приложения
    _activeChatRef.onDisconnect().remove();
  }

  void _clearActiveChat() {
    _activeChatRef.remove();
    _activeChatRef.onDisconnect().cancel();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Если приложение свернули — снимаем активный чат, чтобы не читать сообщения в фоне
    if (state == AppLifecycleState.resumed) {
      _setActiveChat();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _clearActiveChat();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    // Пользователь покинул чат — сбрасываем activeChatId
    _clearActiveChat();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<MessageThreadBloc, MessageThreadState>(
      listener: (context, state) {
        if (state is ThreadDeleted) {
          context.go('/');

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Собеседник удалил этот чат'),
              duration: Duration(seconds: 3),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      },
      child: Scaffold(
        appBar: AppBar(
          titleSpacing: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => context.pop(),
          ),
          title: InkWell(
            onTap: () {
              // Используем pushNamed, чтобы экран треда оставался в стеке
              context.pushNamed(
                'chatInfo',
                pathParameters: {'chatId': widget.chatId},
              );
            },
            child: Row(
              children: [
                OnlineBadgeAvatar(
                  userId: widget.peerId,
                  displayName: widget.isGroup
                      ? widget.groupName ?? 'Нет названия группы'
                      : widget.peerName,
                  avatarUrl: widget.isGroup
                      ? widget.groupAvatar
                      : widget.peerAvatar,
                  radius: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        widget.isGroup
                            ? widget.groupName ?? 'Нет названия группы'
                            : widget.peerName,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (widget.isGroup)
                      // Отображение "X участников, Y в сети"
                        GroupPresenceSubtitle(participantIds: widget.participants)
                      else if (widget.peerId.isNotEmpty)
                        UserPresenceSubtitle(peerId: widget.peerId)
                      else
                        const Text(
                          'не в сети',
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        body: BlocBuilder<MessageThreadBloc, MessageThreadState>(
          builder: (context, state) {
            if (state is ThreadLoading) {
              return const Center(child: CircularProgressIndicator());
            }
            if (state is ThreadDeleted) {
              return const SizedBox.shrink();
            }
            if (state is ThreadError) {
              return Center(child: Text("Ошибка: ${state.message}"));
            }
            if (state is ThreadLoaded) {
              return Column(
                children: [
                  OfflineBanner(),
                  Expanded(
                    child: ListView.builder(
                      reverse: true,
                      itemCount: state.messages.length,
                      itemBuilder: (context, index) {
                        final message = state.messages[index];
                        final isMe = message.senderId == widget.currentUserId;

                        // В reverse: true предыдущее по хронологии сообщение находится по индексу (index + 1)
                        final bool hasPrevMessage = index + 1 < state.messages.length;
                        final prevMessage = hasPrevMessage ? state.messages[index + 1] : null;

                        // Следующее по хронологии (более новое) сообщение находится по индексу (index - 1)
                        final bool hasNextMessage = index - 1 >= 0;
                        final nextMessage = hasNextMessage ? state.messages[index - 1] : null;

                        // Является ли текущее сообщение началом цепочки (первым, отправленным автором)?
                        // Первое в серии, если выше нет сообщения или у него другой автор
                        final bool isFirstInGroup = !hasPrevMessage || prevMessage?.senderId != message.senderId;

                        // Является ли текущее сообщение концом цепочки (последним)?
                        final bool isLastInGroup = !hasNextMessage || nextMessage?.senderId != message.senderId;
                        return MessageBubble(
                          key: ValueKey(message.id),
                          message: message,
                          isMe: isMe,
                          isGroup: widget.isGroup,
                          // Имя автора показываем только в группе, только для чужих сообщений и только у первого в серии
                          showSenderName: widget.isGroup && !isMe && isFirstInGroup,
                          // Аватар автора показываем у последнего в серии (снизу)
                          showAvatar: widget.isGroup && !isMe && isFirstInGroup,
                          isFirstInGroup: isFirstInGroup,
                          isLastInGroup: isLastInGroup,
                        );
                      },
                    ),
                  ),
                  AnimatedCrossFade(
                    firstChild: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16.0,
                        vertical: 6.0,
                      ),
                      child: Row(
                        children: [
                          const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'печатает...',
                            style: TextStyle(
                              fontSize: 13,
                              fontStyle: FontStyle.italic,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    secondChild: const SizedBox.shrink(),
                    crossFadeState: state.isPeerTyping
                        ? CrossFadeState.showFirst
                        : CrossFadeState.showSecond,
                    duration: const Duration(milliseconds: 200),
                  ),
                  MessageInputWidget(
                    onSendText: (text) {
                      context.read<MessageThreadBloc>().add(
                        TypingChanged(
                          widget.chatId,
                          widget.currentUserId,
                          false,
                        ),
                      );
                      context.read<MessageThreadBloc>().add(
                        SendTextMessage(
                          text: text.trim(),
                          senderId: widget.currentUserId,
                          chatId: widget.chatId,
                        ),
                      );
                    },
                    onTypingChanged: (isTyping) {
                      context.read<MessageThreadBloc>().add(
                        TypingChanged(
                          widget.chatId,
                          widget.currentUserId,
                          isTyping,
                        ),
                      );
                    },
                    onAttachmentTap: () {},
                    onRecordAudio: () {},
                  ),
                ],
              );
            }
            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }
}
