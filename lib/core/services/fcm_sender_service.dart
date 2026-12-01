import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import 'package:googleapis_auth/auth_io.dart';
import 'package:http/http.dart' as http;

class FcmSenderService {
  FcmSenderService._internal();
  static final FcmSenderService instance = FcmSenderService._internal();

  // Путь к файлу сервисного аккаунта в assets
  static const String _serviceAccountPath = 'assets/config/service-account.json';

  // Скоуп доступа для Firebase Cloud Messaging
  static const List<String> _scopes = [
    'https://www.googleapis.com/auth/firebase.messaging',
  ];

  String? _projectId;

  /// Получение временного OAuth 2.0 Bearer-токена
  Future<String> _getAccessToken() async {
    final jsonString = await rootBundle.loadString(_serviceAccountPath);
    final serviceAccountMap = jsonDecode(jsonString) as Map<String, dynamic>;

    _projectId = serviceAccountMap['project_id'] as String?;

    final credentials = ServiceAccountCredentials.fromJson(serviceAccountMap);
    final client = await clientViaServiceAccount(credentials, _scopes);

    final token = client.credentials.accessToken.data;
    client.close();

    return token;
  }

  /// Отправка Push-уведомления через FCM HTTP v1
  Future<bool> sendPushNotification({
    required String recipientFcmToken,
    required String title,
    required String body,
    required Map<String, String> data,
  }) async {
    try {
      final accessToken = await _getAccessToken();

      if (_projectId == null || _projectId!.isEmpty) {
        throw Exception('Не удалось определить project_id из service-account.json');
      }

      final url = Uri.parse(
        'https://fcm.googleapis.com/v1/projects/$_projectId/messages:send',
      );

      final payload = {
        'message': {
          'token': recipientFcmToken,
          'notification': {
            'title': title,
            'body': body,
          },
          'data': data,
          'android': {
            'priority': 'HIGH',
            'notification': {
              'sound': 'default',
              'channel_id': 'high_importance_channel',
            },
          },
          'apns': {
            'payload': {
              'aps': {
                'sound': 'default',
                'badge': 1,
              },
            },
          },
        },
      };

      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
        body: jsonEncode(payload),
      );

      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }
}