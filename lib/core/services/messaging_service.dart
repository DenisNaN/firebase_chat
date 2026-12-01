import 'dart:async';
import 'package:chat_with_firebase/core/di/init_dependencies.dart';
import 'package:chat_with_firebase/core/router/app_router.dart';
import 'package:chat_with_firebase/features/chat/domain/repositories/chat_repository.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

// Top-level фоновый обработчик (обязан быть вне классов)
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Обработка фонового сообщения (например, логирование или обновление локального кэша)
  debugPrint('Фоновое сообщение FCM: ${message.messageId}');
}

class MessagingService {
  final FirebaseMessaging _fcm;
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  StreamSubscription<RemoteMessage>? _foregroundSubscription;
  StreamSubscription<RemoteMessage>? _openedAppSubscription;
  StreamSubscription<String>? _registrationSubscription;

  MessagingService({
    FirebaseMessaging? fcm,
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _fcm = fcm ?? FirebaseMessaging.instance,
        _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  /// Инициализация сервиса
  Future<void> initialize({
    required Function(String chatId) onChatTap,
  }) async {
    // 1. Запрос системных разрешений
    final settings = await _fcm.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );

    if (settings.authorizationStatus == AuthorizationStatus.denied) {
      debugPrint('Уведомления запрещены пользователем');
      return;
    }

    // 2. Включаем показ баннеров на iOS в активном состоянии
    await _fcm.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );

    // 3. Регистрация фонового обработчика
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    // 4. Обработка открытия из состояния Terminated (убито)
    final initialMessage = await _fcm.getInitialMessage();
    if (initialMessage != null) {
      final chatId = initialMessage.data['chatId'];
      if (chatId != null && chatId is String) {
        onChatTap(chatId);
      }
    }

    // 5. Обработка клика по пушу из фона (Background)
    _openedAppSubscription = FirebaseMessaging.onMessageOpenedApp.listen((message) {
      final chatId = message.data['chatId'];
      if (chatId != null && chatId is String) {
        onChatTap(chatId);
      }
    });

    // 6. Получение сообщений в активном приложении (Foreground)
    _foregroundSubscription = FirebaseMessaging.onMessage.listen((message) {
      debugPrint('Получено сообщение на переднем плане: ${message.notification?.title}');
    });

    // 7. Подписка на стрим регистрации ДО вызова register()
    _registrationSubscription = _fcm.onRegistered.listen(
          (newToken) async {
        if (newToken.isNotEmpty) {
          await _saveTokenToFirestore(newToken);
        }
      },
      onError: (error) {
        debugPrint('Ошибка регистрации токена: $error');
      },
    );

    // 8. Регистрация устройства в FCM
    await registerDevice();
  }

  /// Регистрация инстанса приложения в Firebase Cloud Messaging
  Future<void> registerDevice({String? vapidKey}) async {
    try {
      await _fcm.register(vapidKey: vapidKey);
    } catch (e) {
      debugPrint('Ошибка при вызове _fcm.register(): $e');
    }
  }

  Future<void> _saveTokenToFirestore(String token) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;

    await _firestore.collection('users').doc(uid).set({
      'fcmToken': token,
      'fcmTokenUpdatedAt': FieldValue.serverTimestamp(),
      'platform': defaultTargetPlatform.name,
    }, SetOptions(merge: true));
  }

  /// Удаление токена при выходе из аккаунта
  Future<void> deleteTokenOnLogout() async {
    final uid = _auth.currentUser?.uid;
    if (uid != null) {
      await _firestore.collection('users').doc(uid).update({
        'fcmToken': FieldValue.delete(),
      });
    }
    try {
      await _fcm.unregister();
    } catch (e) {
      debugPrint('Ошибка при вызове _fcm.unregister(): $e');
    }
  }

  void dispose() {
    _foregroundSubscription?.cancel();
    _openedAppSubscription?.cancel();
    _registrationSubscription?.cancel();
  }
}

Future<void> initMessaging(AppRouter appRouter) async {
  await getIt<MessagingService>().initialize(
    onChatTap: (chatId) async {
      try {
        // 1. Получаем полные данные о чате из репозитория
        final chat = await getIt<ChatRepository>().getChatById(chatId);

        if (chat == null) return;

        // 2. Переходим с полным набором параметров
        appRouter.appRouter.goNamed(
          'thread',
          pathParameters: {'chatId': chat.id},
          queryParameters: {
            'isGroup': chat.isGroup.toString(),
            'peerId': chat.peerId,
            'peerName': chat.peerName,
            'peerAvatar': chat.peerAvatar,
            'groupName': chat.groupName,
            'groupAvatar': chat.groupAvatar,
            'participants': chat.participants.join(','),
          },
        );
      } catch (e) {
        // Если произошла ошибка сети или чат не найден,
        // открываем экран с минимальным набором, чтобы пользователь все равно попал в тред
        appRouter.appRouter.goNamed(
          'thread',
          pathParameters: {'chatId': chatId},
        );
      }
    },
  );
}