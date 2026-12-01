import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/contact_entity.dart';
import '../../domain/repositories/contacts_repository.dart';
import '../models/contact_model.dart';

class ContactsRepositoryImpl implements ContactsRepository {
  final FirebaseFirestore firestore;

  ContactsRepositoryImpl({required this.firestore});

  @override
  Stream<List<ContactEntity>> getContactsStream(String currentUserId) {
    return firestore
        .collection('users')
        .orderBy('displayName')
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .where((doc) => doc.id != currentUserId) // исключаем себя
          .map((doc) => ContactModel.fromFirestore(doc))
          .toList();
    });
  }

  @override
  Future<String> getOrCreateDirectChat({
    required String currentUserId,
    required String currentUserName,
    required String currentUserAvatar,
    required ContactEntity peer,
  }) async {
    // 1. Ищем существующий диалог между двумя пользователями
    final query = await firestore
        .collection('chats')
        .where('isGroup', isEqualTo: false)
        .where('participants', arrayContains: currentUserId)
        .get();

    for (final doc in query.docs) {
      final participants = List<String>.from(doc.data()['participants'] ?? []);
      if (participants.contains(peer.id)) {
        return doc.id; // чат уже существует
      }
    }

    // 2. Если чата нет, создаем новый документ в коллекции 'chats'
    final newChatDoc = firestore.collection('chats').doc();
    final now = FieldValue.serverTimestamp();

    await newChatDoc.set({
      'isGroup': false,
      'participants': [currentUserId, peer.id],
      'participantsData': {
        currentUserId: {
          'name': currentUserName,
          'avatar': currentUserAvatar,
          'isOnline': true,
        },
        peer.id: {
          'name': peer.name,
          'avatar': peer.avatarUrl,
          'isOnline': peer.isOnline,
        },
      },
      'unreadCounts': {
        currentUserId: 0,
        peer.id: 0,
      },
      'typing': {
        currentUserId: false,
        peer.id: false,
      },
      'pinnedBy': [],
      'lastMessage': null,
      'createdAt': now,
      'updatedAt': now,
    });

    return newChatDoc.id;
  }
}