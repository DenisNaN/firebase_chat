import 'package:chat_with_firebase/core/di/init_dependencies.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import '../../data/datasources/presence_datasource.dart';

class OnlineBadgeAvatar extends StatelessWidget {
  final String userId;
  final String displayName;
  final String? avatarUrl;
  final double radius;

  const OnlineBadgeAvatar({
    super.key,
    required this.userId,
    required this.displayName,
    this.avatarUrl,
    this.radius = 24,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder(
      stream: PresenceDataSource(database: getIt.get<FirebaseDatabase>()).getUserPresenceStream(userId),
      builder: (context, snapshot) {
        final isOnline = snapshot.data?.isOnline ?? false;

        return Stack(
          clipBehavior: Clip.none,
          children: [
            CircleAvatar(
              radius: radius,
              backgroundImage: (avatarUrl != null && avatarUrl!.isNotEmpty)
                  ? NetworkImage(avatarUrl!)
                  : null,
              child: (avatarUrl == null || avatarUrl!.isEmpty)
                  ? Text(
                displayName.isNotEmpty ? displayName[0].toUpperCase() : '?',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: radius * 0.8),
              )
                  : null,
            ),
            if (isOnline)
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  width: radius * 0.55,
                  height: radius * 0.55,
                  decoration: BoxDecoration(
                    color: const Color(0xFF34C759), // Зеленая точка онлайн
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Theme.of(context).scaffoldBackgroundColor,
                      width: 2.2,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}