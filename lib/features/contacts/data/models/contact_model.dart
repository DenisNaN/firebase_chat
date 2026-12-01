import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/contact_entity.dart';

class ContactModel extends ContactEntity {
  const ContactModel({
    required super.id,
    required super.name,
    super.email,
    super.avatarUrl,
    super.statusText,
    super.isOnline,
    super.lastSeen,
  });

  factory ContactModel.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    return ContactModel(
      id: doc.id,
      name: data['displayName'] ?? data['name'] ?? 'Без имени',
      email: data['email'] ?? '',
      avatarUrl: data['photoUrl'] ?? data['avatarUrl'] ?? '',
      statusText: data['statusText'] ?? (data['isOnline'] == true ? 'в сети' : 'был(а) недавно'),
      isOnline: data['isOnline'] ?? false,
      lastSeen: (data['lastSeen'] as Timestamp?)?.toDate(),
    );
  }
}