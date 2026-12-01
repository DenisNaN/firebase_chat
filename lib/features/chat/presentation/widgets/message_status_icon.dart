import 'package:chat_with_firebase/features/chat/domain/entities/message.dart';
import 'package:flutter/material.dart';

class MessageStatusIcon extends StatelessWidget {
  final MessageStatus status;
  final VoidCallback? onRetry;

  const MessageStatusIcon({
    super.key,
    required this.status,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    switch (status) {
      case MessageStatus.sending:
        return const SizedBox(
          width: 12,
          height: 12,
          child: CircularProgressIndicator(
            strokeWidth: 1.5,
            valueColor: AlwaysStoppedAnimation<Color>(Colors.white70),
          ),
        );

      case MessageStatus.sent:
        return const Icon(
          Icons.check,
          size: 15,
          color: Colors.white70,
        );

      case MessageStatus.delivered:
        return const Icon(
          Icons.done_all,
          size: 15,
          color: Colors.white70,
        );

      case MessageStatus.read:
        return const Icon(
          Icons.done_all,
          size: 15,
          color: Color(0xFF34C759), // Зелёный статус прочтения iOS
        );

      case MessageStatus.error:
        return InkWell(
          onTap: onRetry,
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline, size: 14, color: Colors.redAccent),
              SizedBox(width: 2),
              Text(
                'Ошибка',
                style: TextStyle(
                  fontSize: 10,
                  color: Colors.redAccent,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        );
    }
  }
}