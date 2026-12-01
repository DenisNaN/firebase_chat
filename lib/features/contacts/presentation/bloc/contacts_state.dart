import 'package:chat_with_firebase/features/contacts/domain/entities/contact_entity.dart';
import 'package:equatable/equatable.dart';

abstract class ContactsState extends Equatable {
  const ContactsState();
  @override
  List<Object?> get props => [];
}

class ContactsLoading extends ContactsState {}

class ContactsLoaded extends ContactsState {
  final List<ContactEntity> allContacts;
  final List<ContactEntity> filteredContacts;
  final String searchQuery;

  const ContactsLoaded({
    required this.allContacts,
    required this.filteredContacts,
    this.searchQuery = '',
  });

  ContactsLoaded copyWith({
    List<ContactEntity>? allContacts,
    List<ContactEntity>? filteredContacts,
    String? searchQuery,
  }) {
    return ContactsLoaded(
      allContacts: allContacts ?? this.allContacts,
      filteredContacts: filteredContacts ?? this.filteredContacts,
      searchQuery: searchQuery ?? this.searchQuery,
    );
  }

  @override
  List<Object?> get props => [allContacts, filteredContacts, searchQuery];
}

class ChatCreatingInProgress extends ContactsState {}

class ChatReadyToOpen extends ContactsState {
  final String chatId;
  final String peerName;
  final String peerAvatar;
  final String peerId;

  const ChatReadyToOpen({
    required this.chatId,
    required this.peerName,
    required this.peerAvatar,
    required this.peerId,
  });

  @override
  List<Object?> get props => [chatId, peerName, peerAvatar, peerId];
}

class ContactsError extends ContactsState {
  final String message;
  const ContactsError(this.message);
  @override
  List<Object?> get props => [message];
}