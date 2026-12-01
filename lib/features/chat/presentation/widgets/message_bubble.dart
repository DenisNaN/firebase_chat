import 'package:flutter/material.dart';

import '../../domain/entities/message.dart';

class MessageBubble extends StatelessWidget {
  final MessageEntity message;
  final bool isMe;
  final bool isGroup;
  final bool showSenderName;
  final bool showAvatar;
  final bool isFirstInGroup;
  final bool isLastInGroup;

  const MessageBubble({
    super.key,
    required this.message,
    required this.isMe,
    this.isGroup = false,
    this.showSenderName = false,
    this.showAvatar = false,
    this.isFirstInGroup = true,
    this.isLastInGroup = true,
  });

  Color _getSenderColor(String senderId) {
    final colors = [
      Colors.blue.shade700,
      Colors.green.shade700,
      Colors.orange.shade800,
      Colors.purple.shade700,
      Colors.teal.shade700,
      Colors.pink.shade700,
    ];
    final hash = senderId.hashCode.abs();
    return colors[hash % colors.length];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final bubbleColor = isMe
        ? (isDark ? const Color(0xFF1E5BB0) : const Color(0xFF007AFF))
        : (isDark ? const Color(0xFF1F2937) : const Color(0xFFE5E7EB));

    final textColor = isMe
        ? Colors.white
        : (isDark ? Colors.white : const Color(0xFF111827));

    final senderName = message.senderName?.isNotEmpty == true
        ? message.senderName!
        : 'Участник';

    final isExistAvatar =
        message.senderAvatar != null &&
        message.senderAvatar!.isNotEmpty &&
        message.senderAvatar!.contains('https:');

    return Padding(
      padding: const EdgeInsets.only(left: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showSenderName) ...[
            Padding(
              padding: const EdgeInsets.only(left: 40.0),
              child: Text(
                senderName,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: _getSenderColor(message.senderId),
                ),
              ),
            ),
          ],
          Row(
            mainAxisAlignment: isMe
                ? MainAxisAlignment.end
                : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!isMe && isGroup) ...[
                SizedBox(
                  width: 32,
                  height: 32,
                  child: showAvatar
                      ? CircleAvatar(
                          radius: 16,
                          backgroundColor: _getSenderColor(message.senderId),
                          backgroundImage: isExistAvatar
                              ? NetworkImage(message.senderAvatar!)
                              : null,
                          child: !isExistAvatar
                              ? Text(
                                  senderName.isNotEmpty
                                      ? senderName[0].toUpperCase()
                                      : '?',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                )
                              : null,
                        )
                      : const SizedBox.shrink(),
                ),
              ],
              Align(
                alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  margin: EdgeInsets.only(
                    bottom: isMe ? 6 : 4,
                    left: 8,
                    right: isMe ? 12 : 8,
                  ),
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width * 0.76,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: bubbleColor,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(16),
                      topRight: const Radius.circular(16),
                      bottomLeft: Radius.circular(isMe ? 16 : 4),
                      bottomRight: Radius.circular(isMe ? 4 : 16),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      _buildContent(textColor),
                      const SizedBox(height: 3),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SizedBox(width: 8),
                          if (!isMe) ...[
                            Text(
                              "${message.timestamp.hour.toString().padLeft(2, '0')}:${message.timestamp.minute.toString().padLeft(2, '0')}",
                              style: TextStyle(
                                fontSize: 10,
                                color: isMe ? Colors.white70 : Colors.black45,
                              ),
                            ),
                          ],
                          if (isMe) ...[
                            const SizedBox(width: 4),
                            // Время и статус прочтения
                            Align(
                              alignment: Alignment.bottomRight,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    _formatTime(message.timestamp),
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: isMe
                                          ? Colors.white70
                                          : Colors.black54,
                                    ),
                                  ),
                                  if (isMe) ...[
                                    const SizedBox(width: 4),
                                    Icon(
                                      message.status == MessageStatus.read
                                          ? Icons.done_all
                                          : Icons.check,
                                      size: 14,
                                      color:
                                          message.status == MessageStatus.read
                                          ? const Color(0xFF34C759)
                                          : Colors.white70,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildContent(Color textColor) {
    switch (message.type) {
      case MessageType.image:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.network(
                message.attachmentUrl ?? '',
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const Icon(Icons.broken_image),
              ),
            ),
            if (message.text.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                message.text,
                style: TextStyle(color: textColor, fontSize: 14),
              ),
            ],
          ],
        );

      case MessageType.audio:
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.play_arrow_rounded, color: textColor, size: 28),
            const SizedBox(width: 8),
            Container(
              width: 100,
              height: 4,
              decoration: BoxDecoration(
                color: textColor.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              "${message.audioDurationSec ?? 0}s",
              style: TextStyle(color: textColor, fontSize: 12),
            ),
          ],
        );

      case MessageType.file:
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.insert_drive_file_rounded, color: textColor, size: 24),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                message.fileName ?? 'Документ',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: textColor, fontWeight: FontWeight.w500),
              ),
            ),
          ],
        );

      case MessageType.text:
        return Text(
          message.text,
          style: TextStyle(color: textColor, fontSize: 15, height: 1.25),
        );
    }
  }

  String _formatTime(DateTime time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}
