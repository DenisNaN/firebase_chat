import 'dart:convert';
import 'package:chat_with_firebase/core/services/fcm_sender_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('FcmSenderService', () {
    final service = FcmSenderService.instance;

    test('является синглтоном', () {
      expect(identical(service, FcmSenderService.instance), isTrue);
    });

    test('sendPushNotification возвращает false при отсутствии или повреждении service-account.json', () async {
      // Имитируем отсутствие файла в assets (или возврат некорректного JSON)
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMessageHandler('flutter/assets', (ByteData? message) async {
        return null; // вернет ошибку загрузки ресурса
      });

      final result = await service.sendPushNotification(
        recipientFcmToken: 'test_token',
        title: 'Заголовок',
        body: 'Текст сообщения',
        data: {'chatId': '123'},
      );

      expect(result, isFalse);
    });

    test('sendPushNotification возвращает false, если project_id пустой', () async {
      final mockJson = jsonEncode({
        'type': 'service_account',
        'project_id': '',
        'private_key': 'invalid_key',
        'client_email': 'test@project.iam.gserviceaccount.com',
      });

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMessageHandler('flutter/assets', (ByteData? message) async {
        final encoded = utf8.encode(mockJson);
        return ByteData.view(Uint8List.fromList(encoded).buffer);
      });

      final result = await service.sendPushNotification(
        recipientFcmToken: 'test_token',
        title: 'Заголовок',
        body: 'Текст',
        data: {},
      );

      expect(result, isFalse);
    });
  });
}