import 'dart:io';

import 'package:chat_with_firebase/features/auth/domain/entities/user_entity.dart';

abstract class AuthRepository {
  Stream<UserEntity?> get authStateChanges;

  Future<UserEntity?> getCurrentUser();

  Future<void> signInWithEmail(String email, String password);

  Future<UserEntity> signUpWithEmail(String email, String password, String name);

  Future<void> signOut();

  Future<UserEntity> updateProfile({
    String? displayName,
    String? photoUrl,
    String? status,
  });

  Future<String> uploadAvatar(File imageFile);
}
