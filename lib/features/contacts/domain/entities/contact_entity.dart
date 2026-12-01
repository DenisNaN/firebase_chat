import 'package:equatable/equatable.dart';

class ContactEntity extends Equatable {
  final String id;
  final String name;
  final String email;
  final String avatarUrl;
  final String statusText;
  final bool isOnline;
  final DateTime? lastSeen;

  const ContactEntity({
    required this.id,
    required this.name,
    this.email = '',
    this.avatarUrl = '',
    this.statusText = 'в сети',
    this.isOnline = false,
    this.lastSeen,
  });

  @override
  List<Object?> get props => [
    id,
    name,
    email,
    avatarUrl,
    statusText,
    isOnline,
    lastSeen,
  ];
}