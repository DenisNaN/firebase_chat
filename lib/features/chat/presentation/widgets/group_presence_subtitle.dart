import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';

class GroupPresenceSubtitle extends StatefulWidget {
  final List<String> participantIds;

  const GroupPresenceSubtitle({
    super.key,
    required this.participantIds,
  });

  @override
  State<GroupPresenceSubtitle> createState() => _GroupPresenceSubtitleState();
}

class _GroupPresenceSubtitleState extends State<GroupPresenceSubtitle> {
  final Map<String, StreamSubscription<DatabaseEvent>> _subscriptions = {};
  final Set<String> _onlineUserIds = {};

  @override
  void initState() {
    super.initState();
    _subscribeToParticipants();
  }

  @override
  void didUpdateWidget(covariant GroupPresenceSubtitle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.participantIds != oldWidget.participantIds) {
      _cancelSubscriptions();
      _onlineUserIds.clear();
      _subscribeToParticipants();
    }
  }

  void _subscribeToParticipants() {
    for (final uid in widget.participantIds) {
      final ref = FirebaseDatabase.instance.ref('status/$uid/isOnline');
      _subscriptions[uid] = ref.onValue.listen((event) {
        final isOnline = event.snapshot.value == true;
        if (!mounted) return;

        setState(() {
          if (isOnline) {
            _onlineUserIds.add(uid);
          } else {
            _onlineUserIds.remove(uid);
          }
        });
      });
    }
  }

  void _cancelSubscriptions() {
    for (final sub in _subscriptions.values) {
      sub.cancel();
    }
    _subscriptions.clear();
  }

  @override
  void dispose() {
    _cancelSubscriptions();
    super.dispose();
  }

  // Склонение слова "участник"
  String _pluralParticipants(int count) {
    if (count % 10 == 1 && count % 100 != 11) {
      return '$count участник';
    } else if (count % 10 >= 2 && count % 10 <= 4 && (count % 100 < 10 || count % 100 >= 20)) {
      return '$count участника';
    } else {
      return '$count участников';
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalCount = widget.participantIds.length;
    final onlineCount = _onlineUserIds.length - 1;

    final totalText = _pluralParticipants(totalCount);

    if (onlineCount == 0) {
      return Text(
        totalText,
        style: const TextStyle(fontSize: 12, color: Colors.grey),
      );
    }

    return RichText(
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      text: TextSpan(
        style: const TextStyle(fontSize: 12, color: Colors.grey),
        children: [
          TextSpan(text: '$totalText, '),
          TextSpan(
            text: '$onlineCount в сети',
            style: const TextStyle(
              color: Color(0xFF34C759),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}