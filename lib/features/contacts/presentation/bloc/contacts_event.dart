import 'package:chat_with_firebase/features/contacts/domain/entities/contact_entity.dart';
import 'package:equatable/equatable.dart';

abstract class ContactsEvent extends Equatable {
  const ContactsEvent();
  @override
  List<Object?> get props => [];
}

class LoadContacts extends ContactsEvent {
  final String currentUserId;
  const LoadContacts(this.currentUserId);
  @override
  List<Object?> get props => [currentUserId];
}

class FilterContacts extends ContactsEvent {
  final String query;
  const FilterContacts(this.query);
  @override
  List<Object?> get props => [query];
}

class SelectContact extends ContactsEvent {
  final ContactEntity contact;
  final String currentUserId;
  final String currentUserName;
  final String currentUserAvatar;

  const SelectContact({
    required this.contact,
    required this.currentUserId,
    required this.currentUserName,
    required this.currentUserAvatar,
  });

  @override
  List<Object?> get props => [contact, currentUserId];
}