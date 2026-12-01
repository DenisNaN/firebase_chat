import 'dart:async';
import 'package:chat_with_firebase/core/services/battery_channel_service.dart';
import 'package:flutter/material.dart';

class BatteryBadge extends StatefulWidget {
  final bool isCompact;

  const BatteryBadge({super.key, this.isCompact = false});

  @override
  State<BatteryBadge> createState() => _BatteryBadgeState();
}

class _BatteryBadgeState extends State<BatteryBadge> {
  int? _batteryLevel;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _fetchBatteryLevel();
    // Обновляем заряд раз в минуту
    _timer = Timer.periodic(const Duration(minutes: 1), (_) {
      _fetchBatteryLevel();
    });
  }

  Future<void> _fetchBatteryLevel() async {
    final level = await BatteryChannelService.getBatteryLevel();
    if (mounted) {
      setState(() => _batteryLevel = level);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Color _getBadgeColor(int level) {
    if (level <= 20) return Colors.redAccent;
    if (level <= 45) return Colors.orangeAccent;
    return const Color(0xFF34C759); // Зеленый
  }

  IconData _getBatteryIcon(int level) {
    if (level <= 15) return Icons.battery_1_bar_rounded;
    if (level <= 35) return Icons.battery_2_bar_rounded;
    if (level <= 60) return Icons.battery_3_bar_rounded;
    if (level <= 85) return Icons.battery_5_bar_rounded;
    return Icons.battery_full_rounded;
  }

  @override
  Widget build(BuildContext context) {
    if (_batteryLevel == null) {
      return const SizedBox.shrink();
    }

    final level = _batteryLevel!;
    final color = _getBadgeColor(level);

    return Column(
      children: [
        Text('Батарейка', style: TextStyle(color: _getBadgeColor(level)),),
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: widget.isCompact ? 6 : 8,
            vertical: 3,
          ),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: color.withValues(alpha: 0.4), width: 1),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _getBatteryIcon(level),
                size: widget.isCompact ? 13 : 15,
                color: color,
              ),
              const SizedBox(width: 3),
              Text(
                '$level%',
                style: TextStyle(
                  fontSize: widget.isCompact ? 11 : 12,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}