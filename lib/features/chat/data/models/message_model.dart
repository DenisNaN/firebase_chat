import 'package:chat_with_firebase/features/chat/domain/entities/message.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class MessageModel extends MessageEntity {
  const MessageModel({
    required super.id,
    required super.chatId,
    required super.senderId,
    super.senderName,
    super.senderAvatar,
    required super.text,
    super.type,
    super.status,
    super.attachmentUrl,
    super.fileName,
    super.fileSize,
    super.audioDurationSec,
    required super.timestamp,
  });

  factory MessageModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? {};

    // Парсинг статуса
    final statusString = data['status'] as String?;
    final status = MessageStatus.values.firstWhere(
          (e) => e.name == statusString,
      orElse: () => MessageStatus.sent,
    );

    // Парсинг типа
    final typeString = data['type'] as String?;
    final type = MessageType.values.firstWhere(
      (e) => e.name == typeString,
      orElse: () => MessageType.text,
    );

    // Парсинг времени (Timestamp Firestore или ISO строка)
    DateTime time;
    final rawTimestamp = data['timestamp'];
    if (rawTimestamp is Timestamp) {
      time = rawTimestamp.toDate();
    } else if (rawTimestamp is String) {
      time = DateTime.tryParse(rawTimestamp) ?? DateTime.now();
    } else {
      time = DateTime.now();
    }

    return MessageModel(
      id: doc.id,
      chatId: data['chatId'] ?? '',
      senderId: data['senderId'] ?? '',
      senderName: data['senderName'] ?? '',
      senderAvatar: data['senderAvatar'] ?? '',
      text: data['text'] ?? '',
      type: type,
      status: status,
      attachmentUrl: data['attachmentUrl'],
      fileName: data['fileName'],
      fileSize: data['fileSize'],
      audioDurationSec: data['audioDurationSec'],
      timestamp: time,
    );
  }

  factory MessageModel.fromFirestoreLastMessage(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? {};

    // Парсинг времени (Timestamp Firestore или ISO строка)
    DateTime time;
    final rawTimestamp = data['lastMessageTime'];
    if (rawTimestamp is Timestamp) {
      time = rawTimestamp.toDate();
    } else if (rawTimestamp is String) {
      time = DateTime.tryParse(rawTimestamp) ?? DateTime.now();
    } else {
      time = DateTime.now();
    }

    return MessageModel(
      id: doc.id,
      chatId: data['chatId'] ?? '',
      senderId: data['lastMessageSenderId'] ?? '',
      text: data['lastMessage'] ?? '',
      timestamp: time,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'chatId': chatId,
      'senderId': senderId,
      'senderName': senderName,
      'senderAvatar': senderAvatar,
      'text': text,
      'type': type.name,
      'status': status.name,
      'attachmentUrl': attachmentUrl,
      'fileName': fileName,
      'fileSize': fileSize,
      'audioDurationSec': audioDurationSec,
      'timestamp': FieldValue.serverTimestamp(),
    };
  }
}
