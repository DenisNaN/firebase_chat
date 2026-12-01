import 'package:bloc_test/bloc_test.dart';
import 'package:chat_with_firebase/core/network/network_cubit.dart';
import 'package:chat_with_firebase/features/chat/presentation/widgets/message_input_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockNetworkCubit extends MockCubit<NetworkStatus> implements NetworkCubit {}

void main() {
  late MockNetworkCubit mockNetworkCubit;

  setUp(() {
    mockNetworkCubit = MockNetworkCubit();
    when(() => mockNetworkCubit.state).thenReturn(NetworkStatus.connected);
  });

  Widget buildInputWidget({
    Function(String)? onSendText,
    Function(bool)? onTypingChanged,
    VoidCallback? onAttachmentTap,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: BlocProvider<NetworkCubit>.value(
          value: mockNetworkCubit,
          child: MessageInputWidget(
            onSendText: onSendText ?? (_) {},
            onTypingChanged: onTypingChanged ?? (_) {},
            onAttachmentTap: onAttachmentTap ?? () {},
            onRecordAudio: () {},
          ),
        ),
      ),
    );
  }

  group('MessageInputWidget Tests', () {
    testWidgets('показывает микрофон, когда поле ввода пустое', (tester) async {
      await tester.pumpWidget(buildInputWidget());

      expect(find.byIcon(Icons.mic_rounded), findsOneWidget);
      expect(find.byIcon(Icons.send_rounded), findsNothing);
      expect(find.byIcon(Icons.attach_file_rounded), findsOneWidget);
    });

    testWidgets('сменяет микрофон на кнопку отправки при вводе текста и триггерит onTypingChanged', (tester) async {
      bool? isTypingResult;

      await tester.pumpWidget(buildInputWidget(
        onTypingChanged: (typing) => isTypingResult = typing,
      ));

      await tester.enterText(find.byType(TextField), 'Привет!');
      await tester.pump();

      expect(find.byIcon(Icons.send_rounded), findsOneWidget);
      expect(find.byIcon(Icons.mic_rounded), findsNothing);
      expect(isTypingResult, isTrue);
    });

    testWidgets('нажатие кнопки отправки вызывает onSendText, очищает поле и возвращает микрофон', (tester) async {
      String? sentMessage;
      bool? isTypingResult;

      await tester.pumpWidget(buildInputWidget(
        onSendText: (text) => sentMessage = text,
        onTypingChanged: (typing) => isTypingResult = typing,
      ));

      await tester.enterText(find.byType(TextField), 'Новое сообщение');
      await tester.pump();

      await tester.tap(find.byIcon(Icons.send_rounded));
      await tester.pump();

      expect(sentMessage, equals('Новое сообщение'));
      expect(isTypingResult, isFalse);
      expect(find.text('Новое сообщение'), findsNothing);
      expect(find.byIcon(Icons.mic_rounded), findsOneWidget);
    });

    testWidgets('в офлайн-режиме поле блокируется и показывается офлайн плейсхолдер', (tester) async {
      when(() => mockNetworkCubit.state).thenReturn(NetworkStatus.disconnected);

      await tester.pumpWidget(buildInputWidget());

      final textField = tester.widget<TextField>(find.byType(TextField));
      expect(textField.enabled, isFalse);
      expect(find.text('Офлайн (нет сети)...'), findsOneWidget);
    });

    testWidgets('нажатие на скрепку в офлайне показывает SnackBar', (tester) async {
      when(() => mockNetworkCubit.state).thenReturn(NetworkStatus.disconnected);

      await tester.pumpWidget(buildInputWidget());

      await tester.tap(find.byIcon(Icons.attach_file_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Отправка файлов недоступна без интернета'), findsOneWidget);
    });
  });
}