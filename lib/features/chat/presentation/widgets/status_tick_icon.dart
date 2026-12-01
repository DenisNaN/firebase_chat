import 'package:flutter/material.dart';
import '../../domain/entities/message.dart';

class StatusTickIcon extends StatelessWidget {
  final MessageStatus status;

  const StatusTickIcon({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    switch (status) {
      case MessageStatus.sending:
        return const Icon(Icons.access_time_rounded, size: 13, color: Colors.grey);
      case MessageStatus.sent:
        return const Icon(Icons.check_rounded, size: 14, color: Colors.grey);
      case MessageStatus.delivered:
        return const Icon(Icons.done_all_rounded, size: 14, color: Colors.grey);
      case MessageStatus.read:
        return const Icon(Icons.done_all_rounded, size: 14, color: Color(0xFF007AFF));
      case MessageStatus.error:
        return const Icon(Icons.error_outline_rounded, size: 14, color: Colors.redAccent);
    }
  }
}