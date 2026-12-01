import 'dart:async';

import 'package:chat_with_firebase/core/di/init_dependencies.dart';
import 'package:flutter/widgets.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class PresenceService with WidgetsBindingObserver {
  final FirebaseDatabase _realtimeDb;
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  PresenceService({
    FirebaseDatabase? realtimeDb,
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _realtimeDb = realtimeDb ?? getIt<FirebaseDatabase>(),
        _firestore = firestore ?? getIt<FirebaseFirestore>(),
        _auth = auth ?? getIt<FirebaseAuth>();

  StreamSubscription<DatabaseEvent>? _connectedSubscription;
  StreamSubscription<User?>? _authSubscription;
  DatabaseReference? _userStatusRef;
  DocumentReference? _userFirestoreRef;

  bool _isInitialized = false;

  /// Инициализация сервиса (вызывается в main.dart после Firebase.initializeApp)
  void init() {
    if (_isInitialized) return;
    _isInitialized = true;

    WidgetsBinding.instance.addObserver(this);

    // Слушаем смену пользователя (вход/выход)
    _authSubscription = _auth.authStateChanges().listen((user) {
      if (user != null) {
        _setupPresence(user.uid);
      } else {
        _tearDownPresence();
      }
    });
  }

  /// Настройка отслеживания и OnDisconnect
  void _setupPresence(String uid) {
    _tearDownPresence();

    _userStatusRef = _realtimeDb.ref('status/$uid');
    _userFirestoreRef = _firestore.collection('users').doc(uid);

    // Ссылка на системный узел RTDB: .info/connected
    final connectedRef = _realtimeDb.ref('.info/connected');

    _connectedSubscription = connectedRef.onValue.listen((event) async {
      final isConnected = (event.snapshot.value as bool?) ?? false;

      if (!isConnected || _userStatusRef == null) {
        return;
      }

      // Данные для состояния ОФФЛАЙН (выполнит сам сервер Firebase при дисконнекте/краше)
      final offlineStatusRtdb = {
        'isOnline': false,
        'lastSeen': ServerValue.timestamp,
      };

      // 1. Регистрируем OnDisconnect в Realtime Database
      await _userStatusRef!.onDisconnect().set(offlineStatusRtdb);

      // 2. Устанавливаем статус ОНЛАЙН
      await setOnline();
    });
  }

  /// Синхронизация статуса в Firestore документ пользователя
  Future<void> _syncToFirestore({required bool isOnline}) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;

    _userFirestoreRef ??= _firestore.collection('users').doc(uid);

    try {
      await _userFirestoreRef!.set({
        'isOnline': isOnline,
        'lastSeen': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Presence sync to Firestore error: $e');
    }
  }

  /// Ручной перевод в офлайн (например, при сворачивании приложения)
  Future<void> setOffline() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;

    _userStatusRef ??= _realtimeDb.ref('status/$uid');

    try {
      await _userStatusRef!.update({
        'isOnline': false,
        'lastSeen': ServerValue.timestamp,
      });
    } catch (e) {
      debugPrint('Presence setOffline RTDB error: $e');
    }

    await _syncToFirestore(isOnline: false);
  }

  /// Ручной перевод в онлайн (при возврате в приложение)
  Future<void> setOnline() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;

    _userStatusRef ??= _realtimeDb.ref('status/$uid');

    try {
      await _userStatusRef!.update({
        'isOnline': true,
        'lastSeen': ServerValue.timestamp,
      });
    } catch (e) {
      debugPrint('Presence setOnline RTDB error: $e');
    }

    await _syncToFirestore(isOnline: true);
  }

  /// Отслеживание жизненного цикла Flutter-приложения
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final user = _auth.currentUser;
    if (user == null) return;

    switch (state) {
      case AppLifecycleState.resumed:
        // 1. Пробуждаем сетевое соединение RTDB, которое могло быть усыплено ОС
        _realtimeDb.goOnline();

        // 2. Убеждаемся, что ссылки инициализированы
        if (_userStatusRef == null) {
          _setupPresence(user.uid);
        } else {
          setOnline();
        }
        break;

      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
      case AppLifecycleState.hidden:
        // Сворачивание или закрытие
        setOffline();
        break;
    }
  }

  /// Метод, вызываемый ПЕРЕД signOut(), пока у пользователя есть права на запись
  Future<void> prepareSignOut() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;

    try {
      // 1. Отменяем хук onDisconnect, чтобы он повторно не сработал
      if (_userStatusRef != null) {
        await _userStatusRef!.onDisconnect().cancel();
      }

      // 2. Явно пишем offline в Realtime Database
      final statusRef = _userStatusRef ?? _realtimeDb.ref('status/$uid');
      await statusRef.update({
        'isOnline': false,
        'lastSeen': ServerValue.timestamp,
      });

      // 3. Явно пишем offline в Firestore
      final firestoreRef =
          _userFirestoreRef ?? _firestore.collection('users').doc(uid);
      await firestoreRef.set({
        'isOnline': false,
        'lastSeen': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Ошибка при переводе в offline перед signOut: $e');
    } finally {
      // 4. Очищаем подписки и ссылки
      await _tearDownPresence();
    }
  }

  /// Очистка при выходе из аккаунта
  Future<void> _tearDownPresence() async {
    await _connectedSubscription?.cancel();
    _connectedSubscription = null;

    if (_userStatusRef != null) {
      try {
        await _userStatusRef!.onDisconnect().cancel();
        await _userStatusRef!.update({
          'isOnline': false,
          'lastSeen': ServerValue.timestamp,
        });
      } catch (_) {}
      _userStatusRef = null;
    }

    if (_userFirestoreRef != null) {
      await _syncToFirestore(isOnline: false);
      _userFirestoreRef = null;
    }
  }

  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _authSubscription?.cancel();
    _tearDownPresence();
  }
}
