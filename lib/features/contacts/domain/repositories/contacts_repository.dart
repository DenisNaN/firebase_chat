import '../entities/contact_entity.dart';

abstract class ContactsRepository {
  /// Получение потока контактов (исключая текущего пользователя)
  Stream<List<ContactEntity>> getContactsStream(String currentUserId);

  /// Находит существующий 1-на-1 чат или создает новый и возвращает его chatId
  Future<String> getOrCreateDirectChat({
    required String currentUserId,
    required String currentUserName,
    required String currentUserAvatar,
    required ContactEntity peer,
  });
}