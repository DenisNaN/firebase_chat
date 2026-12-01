import 'dart:io';

import 'package:chat_with_firebase/core/di/init_dependencies.dart';
import 'package:chat_with_firebase/core/services/hive_client.dart';
import 'package:chat_with_firebase/core/services/messaging_service.dart';
import 'package:chat_with_firebase/core/services/presence_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:path_provider/path_provider.dart';

import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/auth_repository.dart';


class AuthRepositoryImpl implements AuthRepository {
  final FirebaseAuth _firebaseAuth;
  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;
  final FirebaseRemoteConfig _remoteConfig;

  AuthRepositoryImpl({
    FirebaseAuth? firebaseAuth,
    FirebaseFirestore? firestore,
    FirebaseStorage? storage,
    FirebaseRemoteConfig? remoteConfig,
  }) : _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance,
       _firestore = firestore ?? FirebaseFirestore.instance,
       _storage = storage ?? FirebaseStorage.instance,
      _remoteConfig = remoteConfig ?? FirebaseRemoteConfig.instance;

  @override
  Stream<UserEntity?> get authStateChanges {
    return _firebaseAuth.authStateChanges().asyncMap((firebaseUser) async {
      if (firebaseUser == null) return null;
      return _mapFirebaseUserToEntity(firebaseUser);
    });
  }

  @override
  Future<void> signInWithEmail(String email, String password) {
    return _firebaseAuth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  @override
  Future<UserEntity> signUpWithEmail(
    String email,
    String password,
    String name,
  ) async {
    final userCredential = await _firebaseAuth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );

    final user = userCredential.user;
    if (user == null) {
      throw Exception('Не удалось создать пользователя');
    }
    await userCredential.user?.updateDisplayName(name);
    await userCredential.user?.reload();

    const defaultStatus = 'Привет! Я использую Firebase Chat.';

    // Создаем запись пользователя в Firestore
    await _firestore.collection('users').doc(user.uid).set({
      'uid': user.uid,
      'email': user.email,
      'displayName': name,
      'createdAt': FieldValue.serverTimestamp(),
      'aboutMe': defaultStatus,
    });

    return UserEntity(
      uid: user.uid,
      email: user.email ?? email.trim(),
      displayName: name,
      status: defaultStatus,
      photoUrl: null,
    );
  }

  @override
  Future<void> signOut() async {
    try {
      // Сначала ставим статус offline, пока токен еще валиден:
      await PresenceService().prepareSignOut();

      await getIt<MessagingService>().deleteTokenOnLogout();

      // Затем выполняем фактический выход из Firebase:
      await _firebaseAuth.signOut();
    } catch (e) {
      throw Exception('Ошибка выхода из аккаунта: $e');
    }
  }

  @override
  Future<UserEntity?> getCurrentUser() async {
    final firebaseUser = _firebaseAuth.currentUser;
    if (firebaseUser == null) return null;
    return _mapFirebaseUserToEntity(firebaseUser);
  }

  @override
  Future<UserEntity> updateProfile({
    String? displayName,
    String? photoUrl,
    String? status,
  }) async {
    final firebaseUser = _firebaseAuth.currentUser;
    if (firebaseUser == null) {
      throw Exception('Пользователь не авторизован');
    }

    try {
      // 1. Обновляем Firebase Auth профиль (displayName / photoURL)
      if (displayName != null && displayName != firebaseUser.displayName) {
        await firebaseUser.updateDisplayName(displayName.trim());
      }
      if (photoUrl != null && photoUrl != firebaseUser.photoURL) {
        final cleanUrl = photoUrl.trim().isEmpty ? null : photoUrl.trim();
        await firebaseUser.updatePhotoURL(cleanUrl);

        await _firestore.collection('users').doc(firebaseUser.uid).set({
          'photoUrl': cleanUrl ?? '',
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
      // Принудительно перезагружаем данные пользователя в Auth SDK
      await firebaseUser.reload();
      final updatedAuthUser = _firebaseAuth.currentUser ?? firebaseUser;

      // 2. Синхронизируем с Firestore в коллекции users/{uid}
      final Map<String, dynamic> updateData = {
        'updatedAt': FieldValue.serverTimestamp(),
      };
      if (displayName != null) updateData['displayName'] = displayName.trim();
      if (photoUrl != null) updateData['photoUrl'] = photoUrl.trim();
      if (status != null) updateData['status'] = status.trim();

      await _firestore
          .collection('users')
          .doc(updatedAuthUser.uid)
          .set(updateData, SetOptions(merge: true));

      return UserEntity(
        uid: updatedAuthUser.uid,
        email: updatedAuthUser.email ?? '',
        displayName: updatedAuthUser.displayName,
        photoUrl: updatedAuthUser.photoURL,
        status: status,
      );
    } on FirebaseAuthException catch (e) {
      throw e.message ?? 'Ошибка при обновлении профиля';
    } catch (e) {
      throw 'Не удалось обновить профиль: $e';
    }
  }

  Future<UserEntity> _mapFirebaseUserToEntity(User user) async {
    String? status;
    try {
      final doc = await _firestore.collection('users').doc(user.uid).get();
      if (doc.exists) {
        status = doc.data()?['status'] as String?;
      }
    } catch (_) {
      // Если оффлайн или правила еще не настроены, возвращаем данные из Auth
    }

    return UserEntity(
      uid: user.uid,
      email: user.email ?? '',
      displayName: user.displayName,
      photoUrl: user.photoURL,
      status: status,
    );
  }

  @override
  Future<String> uploadAvatar(File imageFile) async {
    final user = _firebaseAuth.currentUser;
    if (user == null) {
      throw Exception('Пользователь не авторизован');
    }

    final uid = user.uid;

    // Проверяем флаг в Remote Config
    bool isStorageEnabled = true;
    try {
      await _remoteConfig.fetchAndActivate();
      isStorageEnabled = _remoteConfig.getBool('use_firebase_storage');
    } catch (_) {
      // Если оффлайн, используем текущее закэшированное значение флага
      isStorageEnabled = _remoteConfig.getBool('use_firebase_storage');
    }

    // ==========================================
    // ВЕТКА: Локальное сохранение через Hive
    // ==========================================
    if (!isStorageEnabled) {
      return _saveLocalAvatar(imageFile, user);
    } else {
      try{
        // 1. Путь к файлу в Firebase Storage: avatars/{uid}.jpg
        final ref = _storage.ref().child('avatars').child('$uid.jpg');

        // 2. Метаданные (content-type помогает браузерам и кэшу)
        final metadata = SettableMetadata(
          contentType: 'image/jpeg',
          customMetadata: {'userId': uid},
        );

        // 3. Загрузка файла
        final uploadTask = await ref.putFile(imageFile, metadata);

        // 4. Получение публичного URL
        final downloadUrl = await uploadTask.ref.getDownloadURL();

        // 5. Обновляем FirebaseAuth профиль (photoURL)
        await user.updatePhotoURL(downloadUrl);

        // 6. Обновляем документ пользователя в Firestore (коллекция users)
        await _firestore.collection('users').doc(uid).set({
          'photoUrl': downloadUrl,
          'hasLocalAvatar': false,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));

        return downloadUrl;
      } catch (e){
        return _saveLocalAvatar(imageFile, user);
      }
    }
  }

  Future<String> _saveLocalAvatar(File imageFile, User user) async {
    // Копируем файл во внутреннюю директорию приложения,
    // чтобы он не пропал из временной папки кэша пикера
    final uid = user.uid;
    final appDir = await getApplicationDocumentsDirectory();
    final localAvatarPath = '${appDir.path}/avatar_$uid.jpg';
    final savedImage = await imageFile.copy(localAvatarPath);

    // Открываем / получаем бокс Hive
    final box = getIt.get<HiveClient>();

    // Сохраняем локальный путь к аватарке по ключу пользователя
    await box.put('local_avatar_path_$uid', savedImage.path);

    // Обновляем Firebase Auth (photoURL принимает путь с префиксом 'file://' или локальный путь)
    await user.updatePhotoURL(savedImage.path);

    // В Firestore можем пометить, что фото хранится локально на этом устройстве
    await _firestore.collection('users').doc(uid).set({
      'hasLocalAvatar': true,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    return savedImage.path;
  }
}
