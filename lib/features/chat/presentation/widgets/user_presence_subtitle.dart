import 'package:chat_with_firebase/core/di/init_dependencies.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import '../../domain/entities/user_presence.dart';
import '../../data/datasources/presence_datasource.dart';

class UserPresenceSubtitle extends StatelessWidget {
  final String peerId;

  const UserPresenceSubtitle({super.key, required this.peerId});

  String _formatLastSeen(DateTime? lastSeen) {
    if (lastSeen == null) return 'не в сети';
    final now = DateTime.now();
    final difference = now.difference(lastSeen);

    if (difference.inSeconds < 60) {
      return 'был(а) только что';
    } else if (difference.inMinutes < 60) {
      return 'был(а) ${difference.inMinutes} мин. назад';
    } else if (difference.inHours < 24) {
      return 'был(а) в ${lastSeen.hour.toString().padLeft(2, '0')}:${lastSeen.minute.toString().padLeft(2, '0')}';
    } else if (difference.inDays == 1) {
      return 'был(а) вчера в ${lastSeen.hour.toString().padLeft(2, '0')}:${lastSeen.minute.toString().padLeft(2, '0')}';
    } else {
      return 'был(а) ${lastSeen.day}.${lastSeen.month.toString().padLeft(2, '0')}';
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<UserPresence>(
      stream: PresenceDataSource(database: getIt.get<FirebaseDatabase>()).getUserPresenceStream(peerId),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Text('подключение...', style: TextStyle(fontSize: 12, color: Colors.grey));
        }

        final presence = snapshot.data!;
        if (presence.isOnline) {
          return const Text(
            'в сети',
            style: TextStyle(
              fontSize: 12,
              color: Color(0xFF34C759),
              fontWeight: FontWeight.w600,
            ),
          );
        }

        return Text(
          _formatLastSeen(presence.lastSeen),
          style: const TextStyle(fontSize: 12, color: Colors.grey),
        );
      },
    );
  }
}