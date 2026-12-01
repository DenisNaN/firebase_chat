import 'package:chat_with_firebase/core/di/init_dependencies.dart';
import 'package:chat_with_firebase/core/services/fcm_sender_service.dart';
import 'package:chat_with_firebase/features/chat/data/models/chat_model.dart';
import 'package:chat_with_firebase/features/chat/domain/entities/chat_entity.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../domain/entities/message.dart';
import '../../domain/repositories/chat_repository.dart';
import '../models/message_model.dart';

class ChatRepositoryImpl implements ChatRepository {
  final FirebaseFirestore firestore;
  final FirebaseAuth firebaseAuth;

  ChatRepositoryImpl({required this.firestore, required this.firebaseAuth});

  @override
  Stream<List<MessageEntity>> getMessagesStream(String chatId) {
    return firestore
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
        .map((doc) => MessageModel.fromFirestore(doc))
        .toList());
  }

  @override
  Stream<List<ChatEntity>> getChatsStream(String userId) {
    return firestore
        .collection('chats')
    // Ищем все диалоги, где текущий пользователь есть в массиве участников
        .where('participants', arrayContains: userId)
        .orderBy('updatedAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => ChatModel.fromFirestore(doc, userId))
          .toList();
    });
  }

  @override
  Future<void> deleteChat(String chatId) async {
    final chatRef = firestore.collection('chats').doc(chatId);
    final messagesRef = chatRef.collection('messages');

    // Удаляем сообщения пачками по 450 штук (лимит Firestore batch — 500)
    while (true) {
      final messagesSnapshot = await messagesRef.limit(450).get();
      if (messagesSnapshot.docs.isEmpty) {
        break;
      }

      final batch = firestore.batch();
      for (final doc in messagesSnapshot.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
    }

    // Удаляем основной документ диалога
    await chatRef.delete();
  }

  @override
  Future<void> sendMessage(String chatId, MessageEntity message) async {
    final messageRef = firestore
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .doc(message.id);

    final currentUser = getIt.get<FirebaseAuth>().currentUser;
    final senderName = currentUser?.displayName?.isNotEmpty == true
        ? currentUser!.displayName!
        : 'Пользователь';

    // 1. Формируем текст для превью и пуша в зависимости от типа сообщения
    String previewText = message.text;
    if (message.text.trim().isEmpty) {
      switch (message.type) {
        case MessageType.image:
          previewText = '📷 Фотография';
          break;
        case MessageType.audio:
          previewText = '🎤 Голосовое сообщение';
          break;
        case MessageType.file:
          previewText = '📎 Файл ${message.fileName ?? ''}'.trim();
          break;
        default:
          previewText = 'Новое сообщение';
      }
    }

    // 2. Сохраняем само сообщение в подколлекцию
    await messageRef.set({
      'chatId': chatId,
      'senderId': message.senderId,
      'senderName': senderName,
      'senderAvatar': currentUser?.photoURL ?? '',
      'text': message.text,
      'type': message.type.name,
      'status': MessageStatus.sent.name,
      'attachmentUrl': message.attachmentUrl,
      'fileName': message.fileName,
      'fileSize': message.fileSize,
      'audioDurationSec': message.audioDurationSec,
      'timestamp': FieldValue.serverTimestamp(),
    });

    // 3. Получаем документ чата, чтобы узнать участников диалога
    final chatDocRef = firestore.collection('chats').doc(chatId);
    final chatSnapshot = await chatDocRef.get();
    final chatData = chatSnapshot.data() ?? {};

    final participants = List<String>.from(chatData['participants'] ?? []);
    final isGroup = chatData['isGroup'] == true;
    final groupName = chatData['groupName'] as String?;

    // Находим всех получателей (все участники, кроме отправителя)
    final recipientIds = participants.where((id) => id != message.senderId).toList();

    // Собираем инкремент счетчиков непрочитанных для получателей
    final Map<String, dynamic> unreadUpdates = {};
    for (final recipientId in recipientIds) {
      unreadUpdates['unreadCounts.$recipientId'] = FieldValue.increment(1);
    }

    // 4. Обновляем метаданные чата
    await chatDocRef.set({
      'lastMessage': previewText,
      'lastMessageSenderId': message.senderId,
      'lastMessageTime': FieldValue.serverTimestamp(),
      ...unreadUpdates,
    }, SetOptions(merge: true));

    // 5. Отправка Push-уведомлений получателям
    if (recipientIds.isNotEmpty) {
      // Получаем токены всех адресатов
      final usersSnapshot = await firestore
          .collection('users')
          .where(FieldPath.documentId, whereIn: recipientIds.take(10).toList())
          .get();

      final pushTitle = isGroup ? (groupName ?? 'Группа') : senderName;
      final pushBody = isGroup ? '$senderName: $previewText' : previewText;

      for (final doc in usersSnapshot.docs) {
        final fcmToken = doc.data()['fcmToken'] as String?;
        if (fcmToken != null && fcmToken.isNotEmpty) {
          // Запускаем отправку асинхронно без блокировки
          FcmSenderService.instance.sendPushNotification(
            recipientFcmToken: fcmToken,
            title: pushTitle,
            body: pushBody,
            data: {
              'chatId': chatId,
              'click_action': 'FLUTTER_NOTIFICATION_CLICK',
            },
          );
        }
      }
    }
  }

  @override
  Future<void> hideChatForUser({required String chatId, required String userId}) async {
    await firestore.collection('chats').doc(chatId).update({
      // Убираем пользователя из списка участников, чтобы getChatsStream перестал его отдавать
      'participants': FieldValue.arrayRemove([userId]),
    });
  }

  @override
  Future<void> sendTypingStatus(String chatId, String userId, bool isTyping) async {
    await firestore.collection('chats').doc(chatId).update({
      'typing.$userId': isTyping,
    });
  }

  @override
  Stream<bool> getTypingStatus(String chatId, String otherUserId) {
    return firestore.collection('chats').doc(chatId).snapshots().map((snapshot) {
      final data = snapshot.data();
      if (data == null || data['typing'] == null) return false;
      return data['typing'][otherUserId] ?? false;
    });
  }

  @override
  Future<String> createGroupChat({
    required String groupName,
    required List<String> memberUserIds,
    String? groupAvatarUrl,
  }) async {
    final currentUserId = firebaseAuth.currentUser?.uid;
    if (currentUserId == null) throw Exception('Пользователь не авторизован');

    // Уникальный список участников включая создателя группы
    final allParticipants = <String>{currentUserId, ...memberUserIds}.toList();

    // Собираем базовые профили участников из коллекции users для быстрого чтения
    final Map<String, dynamic> participantsData = {};

    final usersSnapshot = await firestore
        .collection('users')
        .where(FieldPath.documentId, whereIn: allParticipants.take(30).toList())
        .get();

    for (final doc in usersSnapshot.docs) {
      final userData = doc.data();
      participantsData[doc.id] = {
        'name': userData['displayName'] ?? userData['name'] ?? 'Участник',
        'avatar': userData['photoUrl'] ?? userData['avatar'] ?? '',
        'isOnline': userData['isOnline'] ?? false,
      };
    }

    // Создаем новый документ чата
    final chatDocRef = firestore.collection('chats').doc();

    await chatDocRef.set({
      'id': chatDocRef.id,
      'isGroup': true,
      'groupName': groupName.trim(),
      'groupAvatar': groupAvatarUrl ?? '',
      'createdBy': currentUserId,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'participants': allParticipants,
      'participantsData': participantsData,
      'lastMessage': null,
      'lastMessageText': 'Группа создана',
      'lastMessageTime': FieldValue.serverTimestamp(),
    });

    // Системное сообщение о создании группы
    await chatDocRef.collection('messages').add({
      'id': '',
      'senderId': 'system',
      'text': 'Группа "$groupName" успешно создана',
      'timestamp': FieldValue.serverTimestamp(),
    });

    return chatDocRef.id;
  }

  @override
  Future<ChatEntity?> getChatById(String chatId) async {
    try {
      final docSnapshot = await firestore.collection('chats').doc(chatId).get();

      if (!docSnapshot.exists || docSnapshot.data() == null) {
        return null;
      }

      final currentUserId = firebaseAuth.currentUser?.uid ?? '';
      return ChatModel.fromFirestore(docSnapshot, currentUserId);
    } catch (e) {
      // Логируем ошибку при необходимости
      return null;
    }
  }

  @override
  Future<void> togglePinChat(String chatId, bool isPinned) async {
    final currentUserId = firebaseAuth.currentUser?.uid;
    if (currentUserId == null) return;

    final userDocRef = firestore.collection('users').doc(currentUserId);

    if (isPinned) {
      // Добавляем в избранные
      await userDocRef.set({
        'pinnedChatIds': FieldValue.arrayUnion([chatId]),
      }, SetOptions(merge: true));
    } else {
      // Убираем из избранных
      await userDocRef.set({
        'pinnedChatIds': FieldValue.arrayRemove([chatId]),
      }, SetOptions(merge: true));
    }
  }

  @override
  Stream<List<String>> getPinnedChatIdsStream(String userId) {
    return firestore.collection('users').doc(userId).snapshots().map((snapshot) {
      final data = snapshot.data();
      if (data == null || !data.containsKey('pinnedChatIds')) return <String>[];
      return List<String>.from(data['pinnedChatIds'] ?? []);
    });
  }
}