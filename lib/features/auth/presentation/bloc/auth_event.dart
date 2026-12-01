import 'dart:io';

import 'package:equatable/equatable.dart';
import '../../domain/entities/user_entity.dart';

abstract class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

// События, инициируемые Stream-подпиской на Firebase Auth
class AuthUserChanged extends AuthEvent {
  final UserEntity user;
  const AuthUserChanged(this.user);

  @override
  List<Object?> get props => [user];
}

class AuthUserLoggedOut extends AuthEvent {}

class AuthSignInRequested extends AuthEvent {
  final String email;
  final String password;
  const AuthSignInRequested(this.email, this.password);

  @override
  List<Object?> get props => [email, password];
}

class AuthSignUpRequested extends AuthEvent {
  final String email;
  final String password;
  final String name;
  const AuthSignUpRequested(this.email, this.password, this.name);

  @override
  List<Object?> get props => [email, password, name];
}

class AuthSignOutRequested extends AuthEvent {}

class AuthUpdateProfileRequested extends AuthEvent {
  final String? displayName;
  final String? photoUrl;
  final String? status;

  const AuthUpdateProfileRequested({
    this.displayName,
    this.photoUrl,
    this.status,
  });

  @override
  List<Object?> get props => [displayName, photoUrl, status];
}

class AuthRefreshProfileRequested extends AuthEvent {}

class AuthUploadAvatarRequested extends AuthEvent {
  final File imageFile;
  const AuthUploadAvatarRequested(this.imageFile);

  @override
  List<Object?> get props => [imageFile];
}