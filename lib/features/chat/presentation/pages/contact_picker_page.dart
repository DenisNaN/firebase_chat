import 'package:chat_with_firebase/features/chat/presentation/widgets/create_group_action_tile.dart';
import 'package:chat_with_firebase/features/contacts/presentation/bloc/contacts_event.dart';
import 'package:chat_with_firebase/features/contacts/presentation/bloc/contacts_state.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../contacts/presentation/bloc/contacts_bloc.dart';

class ContactPickerPage extends StatefulWidget {
  const ContactPickerPage({super.key});

  @override
  State<ContactPickerPage> createState() => _ContactPickerPageState();
}

class _ContactPickerPageState extends State<ContactPickerPage> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final currentUserId = FirebaseAuth.instance.currentUser?.uid ?? '';
    if (currentUserId.isNotEmpty) {
      context.read<ContactsBloc>().add(LoadContacts(currentUserId));
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;
    final currentUserId = currentUser?.uid ?? '';
    final currentUserName = currentUser?.displayName ?? 'Пользователь';
    final currentUserAvatar = currentUser?.photoURL ?? '';

    return BlocListener<ContactsBloc, ContactsState>(
      listener: (context, state) {
        if (state is ChatReadyToOpen) {
          // Чат найден/создан в Firestore — переходим в тред сообщений
          context.goNamed(
            'thread',
            pathParameters: {'chatId': state.chatId},
            queryParameters: {
              'peerId': state.peerId,
              'peerName': state.peerName,
              'peerAvatar': state.peerAvatar,
            },
          );
        } else if (state is ContactsError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: Colors.redAccent,
            ),
          );
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Новое сообщение',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              Text(
                'Контакты из Firebase',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 8.0,
              ),
              child: TextField(
                controller: _searchController,
                onChanged: (val) {
                  context.read<ContactsBloc>().add(FilterContacts(val));
                },
                decoration: InputDecoration(
                  hintText: 'Поиск по имени или email...',
                  prefixIcon: const Icon(Icons.search, size: 20),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close, size: 18),
                          onPressed: () {
                            _searchController.clear();
                            context.read<ContactsBloc>().add(
                              const FilterContacts(''),
                            );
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
            CreateGroupActionTile(
              onTap: () {
                context.goNamed('CreateGroup');
              },
            ),
            Expanded(
              child: BlocBuilder<ContactsBloc, ContactsState>(
                builder: (context, state) {
                  if (state is ContactsLoading ||
                      state is ChatCreatingInProgress) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const CircularProgressIndicator(),
                          if (state is ChatCreatingInProgress) ...[
                            const SizedBox(height: 12),
                            const Text('Открываем диалог...'),
                          ],
                        ],
                      ),
                    );
                  }

                  if (state is ContactsLoaded) {
                    final contacts = state.filteredContacts;

                    if (contacts.isEmpty) {
                      return Center(
                        child: Text(
                          state.searchQuery.isEmpty
                              ? 'В базе Firestore пока нет других пользователей'
                              : 'Контакты не найдены',
                          style: const TextStyle(color: Colors.grey),
                        ),
                      );
                    }

                    return ListView.separated(
                      itemCount: contacts.length,
                      separatorBuilder: (_, _) =>
                          const Divider(indent: 72, height: 1),
                      itemBuilder: (context, index) {
                        final contact = contacts[index];
                        return ListTile(
                          onTap: () {
                            context.read<ContactsBloc>().add(
                              SelectContact(
                                contact: contact,
                                currentUserId: currentUserId,
                                currentUserName: currentUserName,
                                currentUserAvatar: currentUserAvatar,
                              ),
                            );
                          },
                          leading: Stack(
                            children: [
                              CircleAvatar(
                                radius: 24,
                                backgroundColor: Theme.of(context)
                                    .colorScheme
                                    .primaryContainer,
                                backgroundImage: contact.avatarUrl.isNotEmpty
                                    ? NetworkImage(contact.avatarUrl)
                                    : null,
                                child: contact.avatarUrl.isEmpty
                                    ? Text(
                                        contact.name.isNotEmpty
                                            ? contact.name[0].toUpperCase()
                                            : '?',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onPrimaryContainer,
                                        ),
                                      )
                                    : null,
                              ),
                              if (contact.isOnline)
                                Positioned(
                                  right: 0,
                                  bottom: 0,
                                  child: Container(
                                    width: 12,
                                    height: 12,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF34C759),
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Theme.of(context)
                                            .scaffoldBackgroundColor,
                                        width: 2,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          title: Text(
                            contact.name,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            contact.email.isNotEmpty
                                ? contact.email
                                : contact.statusText,
                            style: TextStyle(
                              color: contact.isOnline
                                  ? const Color(0xFF34C759)
                                  : Colors.grey,
                              fontSize: 13,
                            ),
                          ),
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
      ),
    );
  }
}
