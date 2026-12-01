import 'package:chat_with_firebase/core/di/init_dependencies.dart';
import 'package:chat_with_firebase/core/network/network_cubit.dart';
import 'package:chat_with_firebase/features/chat/domain/entities/chat_entity.dart';
import 'package:chat_with_firebase/features/chat/domain/repositories/chat_repository.dart';
import 'package:chat_with_firebase/features/chat/presentation/bloc/chat/chat_bloc.dart';
import 'package:chat_with_firebase/features/chat/presentation/bloc/chat/chat_event.dart';
import 'package:chat_with_firebase/features/chat/presentation/bloc/chat/chat_state.dart';
import 'package:chat_with_firebase/features/chat/presentation/widgets/dismissible_chat_entity.dart';
import 'package:chat_with_firebase/features/chat/presentation/widgets/offline_banner.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:implicitly_animated_reorderable_list_2/implicitly_animated_reorderable_list_2.dart';
import 'package:implicitly_animated_reorderable_list_2/transitions.dart';

import '../widgets/chat_tile_widget.dart';

class ChatListPage extends StatefulWidget {
  final String currentUserId;

  const ChatListPage({super.key, required this.currentUserId});

  @override
  State<ChatListPage> createState() => _ChatListPageState();
}

class _ChatListPageState extends State<ChatListPage> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    context.read<ChatBloc>().add(SubscribeToChat(widget.currentUserId));
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<ChatEntity> sortChats(List<ChatEntity> chats, List<String> pinnedIds) {
    final pinnedSet = pinnedIds.toSet();

    final sortedList = List<ChatEntity>.from(chats);
    sortedList.sort((a, b) {
      final aPinned = pinnedSet.contains(a.id);
      final bPinned = pinnedSet.contains(b.id);

      // 1. Сначала идут закреплённые (избранные)
      if (aPinned && !bPinned) return -1;
      if (!aPinned && bPinned) return 1;

      // 2. Внутри своих групп сортируем по времени последнего сообщения
      final aTime =
          a.lastMessage?.timestamp ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bTime =
          b.lastMessage?.timestamp ?? DateTime.fromMillisecondsSinceEpoch(0);
      return bTime.compareTo(aTime);
    });

    return sortedList;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isOffline =
        context.watch<NetworkCubit>().state == NetworkStatus.disconnected;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Чаты',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.account_circle_outlined),
            tooltip: 'Профиль',
            onPressed: () => context.push('/profile'),
          ),
        ],
      ),
      body: Column(
        children: [
          OfflineBanner(),
          // Поле поиска
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 8.0,
            ),
            child: TextField(
              controller: _searchController,
              onChanged: (query) =>
                  context.read<ChatBloc>().add(SearchChats(query)),
              decoration: InputDecoration(
                hintText: 'Поиск по сообщениям...',
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          context.read<ChatBloc>().add(const SearchChats(''));
                        },
                      )
                    : null,
                filled: true,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),

          // Список диалогов
          Expanded(
            child: BlocBuilder<ChatBloc, ChatState>(
              builder: (context, state) {
                if (state is ChatLoading) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (state is ChatError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.cloud_off_rounded,
                            size: 48,
                            color: Colors.redAccent,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            state.message,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 14),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: () => context.read<ChatBloc>().add(
                              SubscribeToChat(widget.currentUserId),
                            ),
                            child: const Text('Повторить попытку'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                if (state is ChatLoaded) {
                  final chats = state.filteredChats;

                  if (chats.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.forum_outlined,
                            size: 56,
                            color: theme.disabledColor,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            state.searchQuery.isEmpty
                                ? 'У вас пока нет активных диалогов'
                                : 'Ничего не найдено по запросу',
                            style: TextStyle(
                              color: theme.hintColor,
                              fontSize: 15,
                            ),
                          ),
                          if (state.searchQuery.isEmpty) ...[
                            const SizedBox(height: 16),
                            FilledButton.tonalIcon(
                              onPressed: () => context.go('/contacts'),
                              icon: const Icon(Icons.person_add_rounded),
                              label: const Text('Начать переписку'),
                            ),
                          ],
                        ],
                      ),
                    );
                  }

                  final currentUserId =
                      getIt.get<FirebaseAuth>().currentUser?.uid ?? '';

                  return StreamBuilder(
                    stream: getIt<ChatRepository>().getPinnedChatIdsStream(
                      currentUserId,
                    ),
                    builder: (context, pinSnapshot) {
                      final pinnedIds = pinSnapshot.data ?? [];
                      final sortedChats = sortChats(chats, pinnedIds);
                      return ImplicitlyAnimatedReorderableList<ChatEntity>(
                        items: sortedChats,
                        areItemsTheSame: (oldItem, newItem) =>
                            oldItem.id == newItem.id,
                        reorderDuration: const Duration(milliseconds: 500),
                        physics: const BouncingScrollPhysics(),
                        itemBuilder: (context, itemAnimation, chat, index) {
                          final isPinned = pinnedIds.contains(chat.id);
                          return Reorderable(
                            key: ValueKey('chat_${chat.id}'),
                            builder: (context, dragAnimation, inDrag) {
                              return SizeFadeTransition(
                                sizeFraction: 0.7,
                                curve: Curves.easeInOut,
                                animation: itemAnimation,
                                child: DismissibleChatEntity(
                                  chat: chat,
                                  child: Material(
                                    color: isPinned
                                        ? Theme.of(context).colorScheme.primary
                                              .withValues(alpha: 0.05)
                                        : Colors.transparent,
                                    child: Column(
                                      children: [
                                        ChatTileWidget(
                                          chat: chat,
                                          isPinned: isPinned,
                                          onTap: () {
                                            context.goNamed(
                                              'thread',
                                              pathParameters: {'chatId': chat.id},
                                              queryParameters: {
                                                'peerName': chat.peerName,
                                                'peerAvatar': chat.peerAvatar,
                                                'peerId': chat.peerId,
                                                'isGroup': chat.isGroup.toString(),
                                                'groupName': chat.groupName,
                                                'groupAvatar': chat.groupAvatar,
                                                'participants': chat.participants
                                                    .join(','),
                                              },
                                            );
                                          },
                                        ),
                                        if(chats.length - 1 != index)
                                          SizedBox(
                                            height: 0.5,
                                            width: double.infinity,
                                            child: DecoratedBox(
                                                decoration: BoxDecoration(
                                                  color: Theme.of(context).dividerColor.withValues(alpha: 0.4),
                                                )
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          );
                        },
                        onReorderFinished: (item, from, to, newItems) {},
                      );
                    },
                  );
                }

                return const SizedBox.shrink();
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Выбрать контакт',
        onPressed: isOffline ? null : () => context.go('/contacts'),
        child: Icon(
          Icons.add_comment_rounded,
          color: isOffline ? Colors.grey : null,
        ),
      ),
    );
  }
}
