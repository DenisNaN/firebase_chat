import 'package:equatable/equatable.dart';
import 'message.dart';

class ChatEntity extends Equatable {
  final String id;
  final String peerId;
  final String peerName;
  final String peerAvatar;
  final MessageEntity? lastMessage;
  final int unreadCount;
  final bool isGroup;
  final String? groupName;
  final String? groupAvatar;
  final List<String> participants;
  final bool isPinned;
  final DateTime updatedAt;

  const ChatEntity({
    required this.id,
    required this.peerId,
    required this.peerName,
    required this.peerAvatar,
    this.lastMessage,
    this.unreadCount = 0,
    this.isGroup = false,
    this.groupName,
    this.groupAvatar,
    required this.participants,
    this.isPinned = false,
    required this.updatedAt,
  });

  @override
  List<Object?> get props => [
    id,
    peerId,
    peerName,
    peerAvatar,
    lastMessage,
    unreadCount,
    isGroup,
    groupName,
    groupAvatar,
    participants,
    isPinned,
    updatedAt,
  ];
}