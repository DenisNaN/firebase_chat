import 'package:chat_with_firebase/core/di/init_dependencies.dart';
import 'package:chat_with_firebase/core/services/messaging_service.dart';
import 'package:chat_with_firebase/core/services/presence_service.dart';
import 'package:chat_with_firebase/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:chat_with_firebase/features/auth/domain/repositories/auth_repository.dart';
import 'package:chat_with_firebase/features/chat/data/repositories/chat_repository_impl.dart';
import 'package:chat_with_firebase/features/chat/domain/repositories/chat_repository.dart';
import 'package:chat_with_firebase/features/chat/presentation/pages/message_thread_page.dart';
import 'package:chat_with_firebase/features/chat/presentation/widgets/message_bubble.dart';
import 'package:chat_with_firebase/features/contacts/data/repositories/contacts_repository_impl.dart';
import 'package:chat_with_firebase/features/contacts/domain/repositories/contacts_repository.dart';
import 'package:chat_with_firebase/main.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mocktail/mocktail.dart';

import '../test/features/chat/presentation/bloc/message_thread_bloc_test.dart';

class MockFirebaseStorage extends Mock implements FirebaseStorage {}
class MockFirebaseRemoteConfig extends Mock implements FirebaseRemoteConfig {}
// Моки для фоновых внешних сервисов
class MockMessagingService extends Mock implements MessagingService {}
class MockPresenceService extends Mock implements PresenceService {}
class MockFirebaseDatabase extends Mock implements FirebaseDatabase {}
class MockDatabaseReference extends Mock implements DatabaseReference {}
class MockChatRepository extends Mock implements ChatRepository {}
class MockDatabaseEvent extends Mock implements DatabaseEvent {}
class MockOnDisconnect extends Mock implements OnDisconnect {}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late MockFirebaseStorage mockStorage;
  late MockFirebaseRemoteConfig mockRemoteConfig;

  late FakeFirebaseFirestore fakeFirestore;
  late MockFirebaseAuth mockAuth;
  late MockMessagingService mockMessagingService;
  late MockPresenceService mockPresenceService;
  late MockFirebaseDatabase mockDb;
  late MockDatabaseReference mockRef;
  late MockChatRepository mockChatRepository;
  late MockOnDisconnect mockOnDisconnect;

  const currentUserId = 'user_me_id';
  const currentUserEmail = 'me@test.com';
  const peerUserId = 'user_peer_id';
  const peerUserName = 'Алексей Смирнов';
  const lastMessage = 'Привет! Обсудим проект?';

  setUpAll(() {
    registerFallbackValue(FakeMessageEntity());
    registerFallbackValue(AppLifecycleState.resumed);
  });

  setUp(() async {
    await Firebase.initializeApp();

    mockStorage = MockFirebaseStorage();
    mockRemoteConfig = MockFirebaseRemoteConfig();
    mockOnDisconnect = MockOnDisconnect();

    // 1. Инициализируем моки Firebase
    fakeFirestore = FakeFirebaseFirestore();
    mockAuth = MockFirebaseAuth(
      signedIn: false,
      mockUser: MockUser(
        uid: currentUserId,
        email: currentUserEmail,
        displayName: 'Моё Имя',
      ),
    );

    mockMessagingService = MockMessagingService();
    mockPresenceService = MockPresenceService();
    mockDb = MockFirebaseDatabase();
    mockRef = MockDatabaseReference();
    mockChatRepository = MockChatRepository();

    when(() => mockRemoteConfig.getString(any())).thenReturn('');
    when(() => mockRemoteConfig.getBool(any())).thenReturn(false);

    when(() => mockDb.ref(any())).thenReturn(mockRef);

    when(() => mockRef.child(any())).thenReturn(mockRef);
    when(() => mockRef.update(any())).thenAnswer((_) async {});
    when(() => mockRef.set(any())).thenAnswer((_) async {});
    when(() => mockRef.remove()).thenAnswer((_) async {});
    when(() => mockRef.onValue).thenAnswer((_) => Stream.value(
      // пустой snapshot или событие
      MockDatabaseEvent(),
    ));
    when(() => mockRef.onDisconnect()).thenReturn(mockOnDisconnect);
    when(() => mockOnDisconnect.cancel()).thenAnswer((_) async {});
    when(() => mockOnDisconnect.cancel()).thenAnswer((_) async {});
    when(() => mockOnDisconnect.set(any())).thenAnswer((_) async {});
    when(() => mockOnDisconnect.remove()).thenAnswer((_) async {});

    when(() => mockMessagingService.initialize(
      onChatTap: any(named: 'onChatTap'),
    )).thenAnswer((_) async {});
    when(() => mockMessagingService.registerDevice())
        .thenAnswer((_) async {});
    when(() => mockMessagingService.deleteTokenOnLogout())
        .thenAnswer((_) async {});
    // Если MessagingService диспоузится:
    when(() => mockMessagingService.dispose())
        .thenReturn(null);

    when(() => mockPresenceService.setOnline()).thenAnswer((_) async {});
    when(() => mockPresenceService.setOffline()).thenAnswer((_) async {});
    when(() => mockPresenceService.init()).thenAnswer((_) async {});
    when(() => mockPresenceService.dispose()).thenAnswer((_) async {});
    when(() => mockPresenceService.prepareSignOut()).thenAnswer((_) async {});
    when(() => mockPresenceService.didChangeAppLifecycleState(any())).thenAnswer((_) async {});

    when(() => mockChatRepository.getMessagesStream(any()))
        .thenAnswer((_) => Stream.value([]));
    when(() => mockChatRepository.getChatsStream(any()))
        .thenAnswer((_) => Stream.value([]));
    when(() => mockChatRepository.getTypingStatus(any(), any()))
        .thenAnswer((_) => Stream.value(false));
    when(() => mockChatRepository.getPinnedChatIdsStream(any()))
        .thenAnswer((_) => Stream.value([]));
    when(() => mockChatRepository.getChatById(any()))
        .thenAnswer((_) async => null);
    when(() => mockChatRepository.createGroupChat(
      groupName: any(named: 'groupName'),
      memberUserIds: any(named: 'memberUserIds'),
      groupAvatarUrl: any(named: 'groupAvatarUrl'),
    )).thenAnswer((_) async => 'mock_group_chat_id');
    when(() => mockChatRepository.deleteChat(any()))
        .thenAnswer((_) async {});
    when(() => mockChatRepository.hideChatForUser(
      chatId: any(named: 'chatId'),
      userId: any(named: 'userId'),
    )).thenAnswer((_) async {});
    when(() => mockChatRepository.sendMessage(any(), any()))
        .thenAnswer((_) async {});
    when(() => mockChatRepository.sendTypingStatus(any(), any(), any()))
        .thenAnswer((_) async {});
    when(() => mockChatRepository.togglePinChat(any(), any()))
        .thenAnswer((_) async {});

    // 2. Предварительно наполняем базу пользователями и диалогом
    await fakeFirestore.collection('users').doc(currentUserId).set({
      'displayName': 'Моё Имя',
      'email': currentUserEmail,
      'isOnline': true,
    });

    await fakeFirestore.collection('users').doc(peerUserId).set({
      'uid': peerUserId,
      'displayName': peerUserName,
      'email': 'alex@test.com',
      'photoUrl': '',
      'isOnline': true,
      'lastSeen': Timestamp.now(),
    });

    // Создаем предварительный чат
    await fakeFirestore.collection('chats').doc('chat_integration_1').set({
      'isGroup': false,
      'groupName': null,
      'groupAvatar': null,
      'participants': [currentUserId, peerUserId],
      'participantsData': { currentUserId: { 'name': 'Моё Имя', 'avatar': '...', 'isOnline': true }, peerUserId: { 'name': peerUserName, 'avatar': '', 'isOnline': true }, },
      'unreadCounts': {
        currentUserId: 2,
        peerUserId: 0,
      },
      'pinnedBy': [currentUserId],
      'typing': {
        currentUserId: false,
        peerUserId: false,
      },
      'chatId': 'chat_integration_1',
      'lastMessage': lastMessage,
      'lastMessageSenderId': peerUserId,
      'lastMessageTime': Timestamp.fromDate(DateTime(2026, 11, 30, 12, 0)),
      'updatedAt': Timestamp.fromDate(DateTime(2026, 11, 30, 12, 0)),
    });

    await fakeFirestore.collection('chats').doc('chat_integration_group').set({
      'isGroup': true,
      'groupName': 'Команда проекта',
      'groupAvatar': 'https://example.com/group_avatar.png',
      'participants': ['user_me', 'peer_1', 'peer_2'],
      'participantsData': {
        'user_me': {
          'name': 'Текущий пользователь',
          'avatar': 'https://example.com/me.png',
        },
        'peer_1': {
          'name': 'Алексей',
          'avatar': '',
        },
        'peer_2': {
          'name': 'Мария',
          'avatar': '',
        },
      },
      'unreadCounts': {
        'user_me': 0,
        'peer_1': 1,
        'peer_2': 1,
      },
      'pinnedBy': [],
      'typing': {},
      'chatId': 'chat_integration_group',
      'lastMessage': 'Встреча перенесена на 14:00',
      'lastMessageSenderId': 'peer_2',
      'lastMessageTime': Timestamp.fromDate(DateTime(2026, 11, 30, 11, 0)),
      'updatedAt': Timestamp.fromDate(DateTime(2026, 11, 30, 11, 0)),
    });

    // 3. Регистрируем зависимости в GetIt
    getIt.registerLazySingleton<AuthRepository>(
          () => AuthRepositoryImpl(
        firebaseAuth: mockAuth,
        firestore: fakeFirestore,
        storage: mockStorage,
        remoteConfig: mockRemoteConfig,
      ),
    );
    if (getIt.isRegistered<FirebaseFirestore>()) getIt.unregister<FirebaseFirestore>();
    if (getIt.isRegistered<FirebaseAuth>()) getIt.unregister<FirebaseAuth>();
    if (getIt.isRegistered<FirebaseDatabase>()) getIt.unregister<FirebaseDatabase>();
    if (getIt.isRegistered<MessagingService>()) getIt.unregister<MessagingService>();
    if (getIt.isRegistered<PresenceService>()) getIt.unregister<PresenceService>();
    if (getIt.isRegistered<ChatRepository>()) getIt.unregister<ChatRepository>();
    if (getIt.isRegistered<ContactsRepository>()) getIt.unregister<ContactsRepository>();

    getIt.registerSingleton<FirebaseFirestore>(fakeFirestore);
    getIt.registerSingleton<FirebaseAuth>(mockAuth);
    getIt.registerSingleton<FirebaseDatabase>(mockDb);
    getIt.registerSingleton<MessagingService>(mockMessagingService);
    getIt.registerSingleton<PresenceService>(mockPresenceService);

    getIt.registerLazySingleton<ChatRepository>(
          () => ChatRepositoryImpl(firestore: fakeFirestore, firebaseAuth: mockAuth),
    );
    getIt.registerLazySingleton<ContactsRepository>(
          () => ContactsRepositoryImpl(firestore: fakeFirestore),
    );
  });

  tearDown(() async {
    await getIt.reset();
  });

  testWidgets(
    'E2E: Вход в аккаунт -> Список чатов -> Переход в диалог -> Отправка сообщения',
        (WidgetTester tester) async {
      // 1. Запускаем приложение
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();

      // -----------------------------------------------------------------------
      // ЭТАП 1: Форма входа
      // -----------------------------------------------------------------------
      final emailField = find.widgetWithText(TextFormField, 'Email');
      final passwordField = find.widgetWithText(TextFormField, 'Пароль');
      final loginButton = find.widgetWithText(ElevatedButton, 'Войти');

      expect(emailField, findsOneWidget);
      expect(passwordField, findsOneWidget);

      // Вводим учетные данные
      await tester.enterText(emailField, currentUserEmail);
      await tester.enterText(passwordField, 'password123');
      await tester.tap(loginButton);
      await tester.pump();

      await tester.pumpAndSettle(const Duration(milliseconds: 100));

      // -----------------------------------------------------------------------
      // ЭТАП 2: Экран списка чатов
      // -----------------------------------------------------------------------
      final peerFinder = find.text(peerUserName);

      // Теперь проверяем наличие
      expect(peerFinder, findsOneWidget);
      expect(find.text(lastMessage), findsOneWidget);

      // -----------------------------------------------------------------------
      // ЭТАП 3: Открытие диалога
      // -----------------------------------------------------------------------
      await tester.tap(find.text(peerUserName));
      await tester.pumpAndSettle();

      expect(find.byType(MessageThreadPage), findsOneWidget);
      expect(find.text(peerUserName), findsWidgets); // В заголовке AppBar

      // -----------------------------------------------------------------------
      // ЭТАП 4: Отправка текстового сообщения
      // -----------------------------------------------------------------------
      const outgoingText = 'Привет! Это интеграционный тест.';
      final inputField = find.byType(TextField);

      // Вводим текст сообщения
      await tester.enterText(inputField, outgoingText);
      await tester.pump();

      // Кнопка микрофона должна смениться на кнопку отправки
      final sendButton = find.byIcon(Icons.send_rounded);
      expect(sendButton, findsOneWidget);

      // Нажимаем «Отправить»
      await tester.tap(sendButton);
      await tester.pumpAndSettle();

      // Поле ввода должно очиститься
      final tf = tester.widget<TextField>(find.byType(TextField));
      expect(tf.controller?.text, isEmpty);

      // -----------------------------------------------------------------------
      // ЭТАП 5: Проверка появления сообщения в ленте сообщений
      // -----------------------------------------------------------------------
      expect(find.byType(MessageBubble), findsAtLeastNWidgets(1));
      expect(find.text(outgoingText), findsOneWidget);

      // Проверяем, что сообщение действительно записалось в Firestore
      final messagesSnapshot = await fakeFirestore
          .collection('chats')
          .doc('chat_integration_1')
          .collection('messages')
          .get();

      final sentInDb = messagesSnapshot.docs.any(
            (doc) => doc.data()['text'] == outgoingText && doc.data()['senderId'] == currentUserId,
      );

      expect(sentInDb, isTrue);
    },
  );
}