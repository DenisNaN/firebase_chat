import 'package:equatable/equatable.dart';
import '../../domain/entities/user_entity.dart';

abstract class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

// Начальное состояние (загрузка данных из Firebase при старте)
class AuthInitial extends AuthState {}

// Промежуточное состояние для индикатора загрузки (например, при входе)
class AuthLoading extends AuthState {}

// Пользователь успешно авторизован
class Authenticated extends AuthState {
  final UserEntity user;
  final bool isUploadingAvatar;

  const Authenticated(this.user, {this.isUploadingAvatar = false});

  Authenticated copyWith({
    UserEntity? user,
    bool? isUploadingAvatar,
  }) {
    return Authenticated(
      user ?? this.user,
      isUploadingAvatar: isUploadingAvatar ?? this.isUploadingAvatar,
    );
  }

  @override
  List<Object?> get props => [user, isUploadingAvatar];
}

// Пользователь не авторизован (экран логина)
class Unauthenticated extends AuthState {}

// Ошибка авторизации (например, неверный пароль)
class AuthError extends AuthState {
  final String message;
  const AuthError(this.message);

  @override
  List<Object?> get props => [message];
}