import 'package:equatable/equatable.dart';

enum MessageType { text, image, audio, file }

enum MessageStatus { sending, sent, delivered, read, error }

class MessageEntity extends Equatable {
  final String id;
  final String chatId;
  final String senderId;
  final String? senderName;
  final String? senderAvatar;
  final String text;
  final MessageType type;
  final MessageStatus status;
  final String? attachmentUrl;
  final String? fileName;
  final int? fileSize;
  final int? audioDurationSec;
  final DateTime timestamp;

  const MessageEntity({
    required this.id,
    required this.chatId,
    required this.senderId,
    this.senderName,
    this.senderAvatar,
    required this.text,
    this.type = MessageType.text,
    this.status = MessageStatus.sent,
    this.attachmentUrl,
    this.fileName,
    this.fileSize,
    this.audioDurationSec,
    required this.timestamp,
  });

  MessageEntity copyWith({
    String? id,
    String? chatId,
    String? senderId,
    String? senderName,
    String? senderAvatar,
    String? text,
    MessageType? type,
    String? attachmentUrl,
    String? fileName,
    int? fileSize,
    int? audioDurationSec,
    DateTime? timestamp,
    MessageStatus? status,
  }) {
    return MessageEntity(
      id: id ?? this.id,
      chatId: chatId ?? this.chatId,
      senderId: senderId ?? this.senderId,
      senderName: senderName ?? this.senderName,
      senderAvatar: senderAvatar ?? this.senderAvatar,
      text: text ?? this.text,
      type: type ?? this.type,
      status: status ?? this.status,
      attachmentUrl: attachmentUrl ?? this.attachmentUrl,
      fileName: fileName ?? this.fileName,
      fileSize: fileSize ?? this.fileSize,
      audioDurationSec: audioDurationSec ?? this.audioDurationSec,
      timestamp: timestamp ?? this.timestamp,
    );
  }

  @override
  List<Object?> get props => [
    id,
    chatId,
    senderId,
    senderName,
    senderAvatar,
    text,
    type,
    status,
    attachmentUrl,
    fileName,
    fileSize,
    audioDurationSec,
    timestamp,
  ];
}
