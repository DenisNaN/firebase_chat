import 'dart:async';

import 'package:chat_with_firebase/features/contacts/domain/entities/contact_entity.dart';
import 'package:chat_with_firebase/features/contacts/domain/repositories/contacts_repository.dart';
import 'package:chat_with_firebase/features/contacts/presentation/bloc/contacts_event.dart';
import 'package:chat_with_firebase/features/contacts/presentation/bloc/contacts_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ContactsBloc extends Bloc<ContactsEvent, ContactsState> {
  final ContactsRepository repository;
  StreamSubscription? _subscription;

  ContactsBloc({required this.repository}) : super(ContactsLoading()) {
    on<LoadContacts>((event, emit) async {
      emit(ContactsLoading());
      await _subscription?.cancel();

      await emit.forEach<List<ContactEntity>>(
        repository.getContactsStream(event.currentUserId),
        onData: (contacts) {
          final query = state is ContactsLoaded ? (state as ContactsLoaded).searchQuery : '';
          final filtered = query.isEmpty
              ? contacts
              : contacts
              .where((c) =>
          c.name.toLowerCase().contains(query.toLowerCase()) ||
              c.email.toLowerCase().contains(query.toLowerCase()))
              .toList();

          return ContactsLoaded(
            allContacts: contacts,
            filteredContacts: filtered,
            searchQuery: query,
          );
        },
        onError: (err, _) => ContactsError(err.toString()),
      );
    });

    on<FilterContacts>((event, emit) {
      if (state is ContactsLoaded) {
        final loaded = state as ContactsLoaded;
        final q = event.query.trim().toLowerCase();
        final filtered = q.isEmpty
            ? loaded.allContacts
            : loaded.allContacts
            .where((c) =>
        c.name.toLowerCase().contains(q) ||
            c.email.toLowerCase().contains(q))
            .toList();

        emit(loaded.copyWith(
          filteredContacts: filtered,
          searchQuery: event.query,
        ));
      }
    });

    on<SelectContact>((event, emit) async {
      final previousState = state;
      emit(ChatCreatingInProgress());
      try {
        final chatId = await repository.getOrCreateDirectChat(
          currentUserId: event.currentUserId,
          currentUserName: event.currentUserName,
          currentUserAvatar: event.currentUserAvatar,
          peer: event.contact,
        );

        emit(ChatReadyToOpen(
          chatId: chatId,
          peerName: event.contact.name,
          peerAvatar: event.contact.avatarUrl,
          peerId: event.contact.id,
        ));
      } catch (e) {
        emit(ContactsError("Не удалось создать чат: $e"));
        if (previousState is ContactsLoaded) {
          emit(previousState);
        }
      }
    });
  }

  @override
  Future<void> close() {
    _subscription?.cancel();
    return super.close();
  }
}