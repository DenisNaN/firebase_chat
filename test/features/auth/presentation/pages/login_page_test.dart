import 'dart:async';
import 'package:bloc_test/bloc_test.dart';
import 'package:chat_with_firebase/core/network/network_cubit.dart';
import 'package:chat_with_firebase/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:chat_with_firebase/features/auth/presentation/bloc/auth_event.dart';
import 'package:chat_with_firebase/features/auth/presentation/bloc/auth_state.dart';
import 'package:chat_with_firebase/features/auth/presentation/pages/login_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}
class MockNetworkCubit extends MockCubit<NetworkStatus> implements NetworkCubit {}
class FakeAuthEvent extends Fake implements AuthEvent {}

void main() {
  late MockAuthBloc mockAuthBloc;
  late MockNetworkCubit mockNetworkCubit;

  setUpAll(() {
    registerFallbackValue(FakeAuthEvent());
  });

  setUp(() {
    mockAuthBloc = MockAuthBloc();
    mockNetworkCubit = MockNetworkCubit();

    when(() => mockNetworkCubit.state).thenReturn(NetworkStatus.connected);
    when(() => mockAuthBloc.state).thenReturn(Unauthenticated());
  });

  Widget buildTestWidget() {
    return MaterialApp(
      home: MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>.value(value: mockAuthBloc),
          BlocProvider<NetworkCubit>.value(value: mockNetworkCubit),
        ],
        child: const LoginPage(),
      ),
    );
  }

  group('LoginPage Widget Tests', () {
    testWidgets('рендерит форму входа по умолчанию', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      expect(find.text('Вход в чат'), findsOneWidget);
      expect(find.widgetWithText(ElevatedButton, 'Войти'), findsOneWidget);
      expect(find.widgetWithText(TextButton, 'Регистрация'), findsOneWidget);
      expect(find.text('Имя'), findsNothing);
      expect(find.text('Повторите пароль'), findsNothing);
    });

    testWidgets('переключает режим на регистрацию по нажатию кнопки', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      // Переключаем режим на регистрацию
      await tester.tap(find.widgetWithText(TextButton, 'Регистрация'));
      await tester.pumpAndSettle();

      expect(find.text('Регистрация'), findsWidgets);
      expect(find.text('Имя'), findsOneWidget);
      expect(find.text('Повторите пароль'), findsOneWidget);
      expect(find.widgetWithText(ElevatedButton, 'Зарегистрировать'), findsOneWidget);
      expect(find.widgetWithText(TextButton, 'Вход'), findsOneWidget);
    });

    testWidgets('показывает ошибки валидации при отправке пустых полей', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      await tester.tap(find.widgetWithText(ElevatedButton, 'Войти'));
      await tester.pump();

      expect(find.text('Поле должно быть заполнено'), findsNWidgets(2));
      verifyNever(() => mockAuthBloc.add(any()));
    });

    testWidgets('отправляет AuthSignInRequested при валидном вводе', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      await tester.enterText(find.widgetWithText(TextFormField, 'Email'), 'test@mail.com');
      await tester.enterText(find.widgetWithText(TextFormField, 'Пароль'), 'password123');

      await tester.tap(find.widgetWithText(ElevatedButton, 'Войти'));
      await tester.pump();

      verify(() => mockAuthBloc.add(
        const AuthSignInRequested('test@mail.com', 'password123'),
      )).called(1);
    });

    testWidgets('показывает CircularProgressIndicator когда состояние AuthLoading', (tester) async {
      when(() => mockAuthBloc.state).thenReturn(AuthLoading());

      await tester.pumpWidget(buildTestWidget());

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('кнопка заблокирована в офлайн-режиме', (tester) async {
      when(() => mockNetworkCubit.state).thenReturn(NetworkStatus.disconnected);

      await tester.pumpWidget(buildTestWidget());

      final button = tester.widget<ElevatedButton>(find.byType(ElevatedButton));
      expect(button.onPressed, isNull);
    });

    testWidgets('показывает SnackBar при получении AuthError', (tester) async {
      final controller = StreamController<AuthState>.broadcast();
      whenListen(
        mockAuthBloc,
        controller.stream,
        initialState: Unauthenticated(),
      );

      await tester.pumpWidget(buildTestWidget());

      controller.add(const AuthError('Неверный пароль'));
      await tester.pump(); // триггерим листенер
      await tester.pump(const Duration(milliseconds: 100)); // даем снекбару появиться

      expect(find.text('Неверный пароль'), findsOneWidget);
      await controller.close();
    });
  });
}