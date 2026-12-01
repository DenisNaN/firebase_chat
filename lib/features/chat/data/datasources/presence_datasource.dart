import 'package:firebase_database/firebase_database.dart';
import '../../domain/entities/user_presence.dart';

class PresenceDataSource {
  final FirebaseDatabase _database;

  PresenceDataSource({FirebaseDatabase? database})
      : _database = database ?? FirebaseDatabase.instance;

  /// Стрим статуса собеседника в реальном времени
  Stream<UserPresence> getUserPresenceStream(String userId) {
    return _database.ref('status/$userId').onValue.map((event) {
      final data = event.snapshot.value as Map<dynamic, dynamic>?;
      if (data == null) {
        return UserPresence(uid: userId, isOnline: false);
      }

      final isOnline = (data['isOnline'] as bool?) ?? false;
      final timestamp = data['lastSeen'] as int?;
      final lastSeen = timestamp != null
          ? DateTime.fromMillisecondsSinceEpoch(timestamp)
          : null;

      return UserPresence(
        uid: userId,
        isOnline: isOnline,
        lastSeen: lastSeen,
      );
    });
  }
}