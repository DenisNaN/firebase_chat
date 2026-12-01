import 'package:chat_with_firebase/features/chat/domain/entities/message.dart';
import 'package:chat_with_firebase/features/chat/presentation/widgets/message_bubble.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final testTimestamp = DateTime(2026, 11, 30, 14, 30);

  Widget buildBubble(Widget bubble) {
    return MaterialApp(
      home: Scaffold(
        body: bubble,
      ),
    );
  }

  group('MessageBubble Widget Tests', () {
    testWidgets('отображает исходящее текстовое сообщение со временем и галочкой', (tester) async {
      final message = MessageEntity(
        id: 'msg_1',
        chatId: 'chat_1',
        senderId: 'me',
        text: 'Привет, как дела?',
        timestamp: testTimestamp,
        type: MessageType.text,
        status: MessageStatus.sent,
      );

      await tester.pumpWidget(buildBubble(
        MessageBubble(
          message: message,
          isMe: true,
        ),
      ));

      expect(find.text('Привет, как дела?'), findsOneWidget);
      expect(find.text('14:30'), findsOneWidget);
      expect(find.byIcon(Icons.check), findsOneWidget);
      expect(find.byIcon(Icons.done_all), findsNothing);
    });

    testWidgets('отображает прочитанный статус (две зеленые галочки) для исходящего сообщения', (tester) async {
      final message = MessageEntity(
        id: 'msg_2',
        chatId: 'chat_1',
        senderId: 'me',
        text: 'Все готово!',
        timestamp: testTimestamp,
        type: MessageType.text,
        status: MessageStatus.read,
      );

      await tester.pumpWidget(buildBubble(
        MessageBubble(
          message: message,
          isMe: true,
        ),
      ));

      expect(find.byIcon(Icons.done_all), findsOneWidget);
    });

    testWidgets('отображает входящее групповое сообщение с именем автора и аватаром-буквой', (tester) async {
      final message = MessageEntity(
        id: 'msg_3',
        chatId: 'group_chat',
        senderId: 'peer_user',
        senderName: 'Олег',
        senderAvatar: '',
        text: 'Коллеги, добрый день',
        timestamp: testTimestamp,
        type: MessageType.text,
      );

      await tester.pumpWidget(buildBubble(
        MessageBubble(
          message: message,
          isMe: false,
          isGroup: true,
          showSenderName: true,
          showAvatar: true,
        ),
      ));

      expect(find.text('Олег'), findsOneWidget);
      expect(find.text('О'), findsOneWidget); // Первая буква в CircleAvatar
      expect(find.text('Коллеги, добрый день'), findsOneWidget);
      expect(find.byIcon(Icons.check), findsNothing); // У входящих нет галочек отправки
    });

    testWidgets('отображает файл-сообщение с иконкой документа', (tester) async {
      final message = MessageEntity(
        id: 'msg_4',
        chatId: 'chat_1',
        senderId: 'peer_1',
        text: '',
        fileName: 'report.pdf',
        timestamp: testTimestamp,
        type: MessageType.file,
      );

      await tester.pumpWidget(buildBubble(
        MessageBubble(
          message: message,
          isMe: false,
        ),
      ));

      expect(find.text('report.pdf'), findsOneWidget);
      expect(find.byIcon(Icons.insert_drive_file_rounded), findsOneWidget);
    });

    testWidgets('отображает аудио-сообщение с кнопкой play и длительностью', (tester) async {
      final message = MessageEntity(
        id: 'msg_5',
        chatId: 'chat_1',
        senderId: 'me',
        text: '',
        audioDurationSec: 15,
        timestamp: testTimestamp,
        type: MessageType.audio,
      );

      await tester.pumpWidget(buildBubble(
        MessageBubble(
          message: message,
          isMe: true,
        ),
      ));

      expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
      expect(find.text('15s'), findsOneWidget);
    });
  });
}