import 'package:equatable/equatable.dart';

class UserPresence extends Equatable {
  final String uid;
  final bool isOnline;
  final DateTime? lastSeen;

  const UserPresence({
    required this.uid,
    required this.isOnline,
    this.lastSeen,
  });

  @override
  List<Object?> get props => [uid, isOnline, lastSeen];
}