import 'dart:async';

import 'package:chat_with_firebase/core/di/init_dependencies.dart';
import 'package:chat_with_firebase/core/services/messaging_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/repositories/auth_repository.dart';
import '../../domain/entities/user_entity.dart';
import 'auth_event.dart';
import 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final AuthRepository _authRepository;
  late final StreamSubscription<UserEntity?> _userSubscription;

  AuthBloc({required this._authRepository})
    : super(
        FirebaseAuth.instance.currentUser != null
            ? Authenticated(
                UserEntity(
                  uid: FirebaseAuth.instance.currentUser!.uid,
                  email: FirebaseAuth.instance.currentUser!.email ?? '',
                  displayName: FirebaseAuth.instance.currentUser!.displayName,
                ),
              )
            : AuthInitial(),
      ) {
    _userSubscription = _authRepository.authStateChanges.listen((user) {
      if (user != null) {
        add(AuthUserChanged(user));
      } else {
        add(AuthUserLoggedOut());
      }
    });

    on<AuthUserChanged>(_onUserChanged);
    on<AuthUserLoggedOut>(_onUserLoggedOut);
    on<AuthSignInRequested>(_onSignInRequested);
    on<AuthSignUpRequested>(_onSignUpRequested);
    on<AuthSignOutRequested>(_onSignOutRequested);
    on<AuthUpdateProfileRequested>(_onUpdateProfileRequested);
    on<AuthRefreshProfileRequested>(_onRefreshProfileRequested);
    on<AuthUploadAvatarRequested>(_onUploadAvatarRequested);
  }

  void _onRefreshProfileRequested(AuthRefreshProfileRequested event, Emitter<AuthState> emit) async {
    final user = await _authRepository.getCurrentUser();
    if (user != null) {
      emit(Authenticated(user));
    }
  }

  void _onUserChanged(AuthUserChanged event, Emitter<AuthState> emit) {
    emit(Authenticated(event.user));
  }

  void _onUserLoggedOut(AuthUserLoggedOut event, Emitter<AuthState> emit) {
    emit(Unauthenticated());
  }

  Future<void> _onSignInRequested(
    AuthSignInRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    try {
      await _authRepository.signInWithEmail(event.email, event.password);
      await getIt<MessagingService>().registerDevice();
    } catch (e) {
      String error = _handleFirebaseAuthError(e as FirebaseAuthException);
      debugPrint(error);
      emit(AuthError(error));
    }
  }

  Future<void> _onSignUpRequested(
    AuthSignUpRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    try {
      final user = await _authRepository.signUpWithEmail(
        event.email,
        event.password,
        event.name,
      );
      emit(Authenticated(user));
    } catch (e) {
      String error = _handleFirebaseAuthError(e as FirebaseAuthException);
      debugPrint(error);
      emit(AuthError(error));
    }
  }

  Future<void> _onSignOutRequested(
    AuthSignOutRequested event,
    Emitter<AuthState> emit,
  ) async {
    try {
      await _authRepository.signOut();
      emit(Unauthenticated());
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }

  Future<void> _onUpdateProfileRequested(
    AuthUpdateProfileRequested event,
    Emitter<AuthState> emit,
  ) async {
    try {
      final updatedUser = await _authRepository.updateProfile(
        displayName: event.displayName,
        photoUrl: event.photoUrl,
        status: event.status,
      );
      emit(Authenticated(updatedUser));
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }

  Future<void> _onUploadAvatarRequested(
      AuthUploadAvatarRequested event,
      Emitter<AuthState> emit,
      ) async {
    if (state is! Authenticated) return;
    final currentState = state as Authenticated;

    emit(currentState.copyWith(isUploadingAvatar: true));
    try {
      final photoUrl = await _authRepository.uploadAvatar(event.imageFile);

      // Получаем обновленные данные пользователя
      final updatedUser = await _authRepository.getCurrentUser();

      emit(Authenticated(
        updatedUser ?? currentState.user.copyWith(photoUrl: photoUrl),
        isUploadingAvatar: false,
      ));
    } catch (e) {
      emit(currentState.copyWith(isUploadingAvatar: false));
      emit(AuthError('Не удалось загрузить аватар: $e'));
    }
  }

  @override
  Future<void> close() {
    _userSubscription.cancel();
    return super.close();
  }

  String _handleFirebaseAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'claims-too-large':
        return 'Полезная нагрузка утверждений, предоставленная setCustomUserClaims(), превышает максимально допустимый размер в 1000 байт.';
      case 'email-already-exists':
      case 'email-already-in-use':
        return 'Указанный адрес электронной почты уже используется существующим пользователем. У каждого пользователя должен быть уникальный адрес электронной почты.';
      case 'id-token-expired':
        return 'Срок действия предоставленного токена идентификатора Firebase истек.';
      case 'id-token-revoked':
        return 'Токен идентификатора Firebase был отозван.';
      case 'insufficient-permission':
        return 'У учетных данных, использованных для инициализации Admin SDK, недостаточно прав для доступа к запрошенному ресурсу Authentication. Инструкции о том, как создать учетные данные с нужными разрешениями и использовать их для аутентификации Admin SDK, приведены в статье Как настроить проект Firebase.';
      case 'internal-error':
        return 'При обработке запроса на сервере Authentication произошла непредвиденная ошибка. Сообщение об ошибке должно содержать ответ от сервера Authentication с дополнительной информацией. Если ошибка не исчезнет, сообщите о ней в канал поддержки по сообщениям об ошибках.';
      case 'invalid-argument':
        return 'Методу Authentication был передан недопустимый аргумент. В сообщении об ошибке должна быть дополнительная информация.';
      case 'invalid-claims':
        return 'Недопустимые атрибуты специальных утверждений, предоставленные setCustomUserClaims().';
      case 'invalid-continue-uri':
        return 'URL продолжения должен быть действительной строкой URL.';
      case 'invalid-creation-time':
        return 'Время создания должно быть указано в виде действительной строки даты в формате UTC.';
      case 'invalid-credential':
        return 'Учетные данные, используемые для аутентификации Admin SDK, нельзя использовать для выполнения нужного действия. Для некоторых методов Authentication, например createCustomToken() и verifyIdToken(), требуется, чтобы SDK был инициализирован с учетными данными сертификата, а не с токеном обновления или учетными данными приложения по умолчанию. Информацию о том, как аутентифицировать Admin SDK с помощью учетных данных сертификата, можно найти в разделе Инициализация SDK.';
      case 'invalid-disabled-field':
        return 'Указанное значение свойства пользователя disabled недействительно. Должно быть логическим значением.';
      case 'invalid-display-name':
        return 'Указанное значение свойства пользователя displayName недействительно. Это должна быть непустая строка.';
      case 'invalid-dynamic-link-domain':
        return 'Указанный домен динамической ссылки не настроен или не авторизован для текущего проекта.';
      case 'invalid-email':
        return 'Указано недопустимое значение свойства пользователя email. Это должен быть строковый адрес электронной почты.';
      case 'invalid-email-verified':
        return 'Указанное значение свойства пользователя emailVerified недействительно. Должно быть логическим значением.';
      case 'invalid-hash-algorithm':
        return 'Алгоритм хеширования должен соответствовать одной из строк в списке поддерживаемых алгоритмов.';
      case 'invalid-hash-block-size':
        return 'Размер блока хеша должен быть допустимым числом.';
      case 'invalid-hash-derived-key-length':
        return 'Длина ключа, полученного с помощью хеширования, должна быть допустимым числом.';
      case 'invalid-hash-key':
        return 'Хеш-ключ должен быть действительным буфером байтов.';
      case 'invalid-hash-memory-cost':
        return 'Значение параметра "Стоимость памяти для хеширования" должно быть допустимым числом.';
      case 'invalid-hash-parallelization':
        return 'Параллелизация хеширования должна быть допустимым числом.';
      case 'invalid-hash-rounds':
        return 'Количество раундов хеширования должно быть допустимым числом.';
      case 'invalid-hash-salt-separator':
        return 'Поле разделителя соли алгоритма хеширования должно содержать действительный буфер байтов.';
      case 'invalid-id-token':
        return 'Указанный токен идентификатора не является действительным токеном идентификатора Firebase.';
      case 'invalid-last-sign-in-time':
        return 'Время последнего входа должно быть указано в виде действительной строки даты в формате UTC.';
      case 'invalid-page-token':
        return 'Недопустимый токен следующей страницы в listUsers(). Оно должно быть допустимой непустой строкой.';
      case 'invalid-password':
      case 'weak-password':
        return 'Указано недопустимое значение свойства пользователя password. Это должна быть строка длиной не менее шести символов.';
      case 'invalid-password-hash':
        return 'Хэш пароля должен быть действительным буфером байтов.';
      case 'invalid-password-salt':
        return 'Соль пароля должна быть действительным буфером байтов.';
      case 'invalid-phone-number':
        return 'Указано недопустимое значение параметра phoneNumber. Он должен быть непустой строкой идентификатора, соответствующей стандарту E.164.';
      case 'invalid-photo-url':
        return 'Указано недопустимое значение свойства пользователя photoURL. Это должен быть URL в виде строки.';
      case 'invalid-provider-data':
        return 'providerData должен быть допустимым массивом объектов UserInfo.';
      case 'invalid-provider-id':
        return 'providerId должен быть действительным идентификатором поддерживаемого поставщика.';
      case 'invalid-oauth-responsetype':
        return 'Только один параметр OAuth responseType должен иметь значение true.';
      case 'invalid-session-cookie-duration':
        return 'Срок действия файла cookie сеанса должен быть действительным числом в миллисекундах в диапазоне от 5 минут до 2 недель.';
      case 'invalid-uid':
        return 'Значение uid должно быть непустой строкой длиной не более 128 символов.';
      case 'invalid-user-import':
        return 'Недопустимая запись пользователя для импорта.';
      case 'maximum-user-count-exceeded':
        return 'Превышено максимально допустимое количество пользователей для импорта.';
      case 'missing-android-pkg-name':
        return 'Если требуется установить приложение Android, необходимо указать название пакета Android.';
      case 'missing-continue-uri':
        return 'В запросе должен быть указан действительный URL продолжения.';
      case 'missing-hash-algorithm':
        return 'При импорте пользователей с хешами паролей необходимо указать алгоритм хеширования и его параметры.';
      case 'missing-ios-bundle-id':
        return 'В запросе отсутствует идентификатор пакета.';
      case 'missing-uid':
        return 'Для выполнения текущей операции требуется идентификатор uid.';
      case 'missing-oauth-client-secret':
        return 'Для включения потока кода OIDC требуется секретный код клиента конфигурации OAuth.';
      case 'operation-not-allowed':
        return 'Указанный поставщик услуг входа отключен для вашего проекта Firebase. Включите его на вкладке Способ входа в разделе Безопасность > Аутентификация консоли Firebase.';
      case 'phone-number-already-exists':
        return 'Указанный адрес phoneNumber уже используется существующим пользователем. У каждого пользователя должен быть уникальный идентификатор phoneNumber.';
      case 'project-not-found':
        return 'Для учетных данных, использованных для инициализации Admin SDK, не найден проект Firebase. Инструкции о том, как создать учетные данные для проекта и использовать их для аутентификации Admin SDK, приведены в статье Как настроить проект Firebase.';
      case 'reserved-claims':
        return 'Один или несколько специальных утверждений пользователя, предоставленных setCustomUserClaims(), зарезервированы. Например, утверждения OIDC, такие как sub, iat, iss, exp, aud, auth_time и т. д., не должны использоваться в качестве ключей для пользовательских утверждений.';
      case 'session-cookie-expired':
        return 'Срок действия предоставленного файла cookie сеанса Firebase истек.';
      case 'session-cookie-revoked':
        return 'Файл cookie сеанса Firebase был отозван.';
      case 'too-many-requests':
        return 'Количество запросов превышает максимально допустимое.';
      case 'uid-already-exists':
        return 'Указанный адрес uid уже используется другим пользователем. У каждого пользователя должен быть уникальный идентификатор uid.';
      case 'unauthorized-continue-uri':
        return 'Домен URL продолжения не добавлен в белый список. Добавьте домен в белый список в консоли Firebase.';
      case 'user-disabled':
        return 'Аккаунт пользователя отключен администратором.';
      case 'user-not-found':
        return 'Нет записи пользователя, соответствующей указанному идентификатору.';
      default:
        return e.message ?? 'Ошибка авторизации (${e.code}).';
    }
  }
}
