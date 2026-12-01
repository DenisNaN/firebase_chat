import 'package:flutter/services.dart';

class BatteryChannelService {
  static const MethodChannel _channel = MethodChannel('com.example.chat/battery');

  /// Получить текущий заряд батареи в процентах (0-100)
  static Future<int?> getBatteryLevel() async {
    try {
      final int result = await _channel.invokeMethod('getBatteryLevel');
      return result;
    } on PlatformException catch (_) {
      return null;
    }
  }
}