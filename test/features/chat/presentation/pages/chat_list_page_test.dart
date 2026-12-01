import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:chat_with_firebase/core/di/init_dependencies.dart';
import 'package:chat_with_firebase/core/network/network_cubit.dart';
import 'package:chat_with_firebase/features/chat/domain/repositories/chat_repository.dart';
import 'package:chat_with_firebase/features/chat/presentation/bloc/chat/chat_bloc.dart';
import 'package:chat_with_firebase/features/chat/presentation/bloc/chat/chat_event.dart';
import 'package:chat_with_firebase/features/chat/presentation/bloc/chat/chat_state.dart';
import 'package:chat_with_firebase/features/chat/presentation/pages/chat_list_page.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockChatBloc extends MockBloc<ChatEvent, ChatState> implements ChatBloc {}
class MockNetworkCubit extends MockCubit<NetworkStatus> implements NetworkCubit {}
class MockChatRepository extends Mock implements ChatRepository {}
class MockFirebaseDatabase extends Mock implements FirebaseDatabase {}
class MockDatabaseReference extends Mock implements DatabaseReference {}

void main() {
  late MockChatBloc mockChatBloc;
  late MockNetworkCubit mockNetworkCubit;
  late MockChatRepository mockChatRepository;
  late MockFirebaseDatabase mockDb;
  late MockDatabaseReference mockRef;
  late StreamController<List<String>> pinnedStreamController;

  setUp(() {
    mockChatBloc = MockChatBloc();
    mockNetworkCubit = MockNetworkCubit();
    mockChatRepository = MockChatRepository();
    mockDb = MockFirebaseDatabase();
    mockRef = MockDatabaseReference();
    pinnedStreamController = StreamController<List<String>>.broadcast();

    when(() => mockNetworkCubit.state).thenReturn(NetworkStatus.connected);
    when(() => mockDb.ref(any())).thenReturn(mockRef);
    when(() => mockRef.onValue).thenAnswer((_) => const Stream.empty());
    when(() => mockChatRepository.getPinnedChatIdsStream(any()))
        .thenAnswer((_) => pinnedStreamController.stream);

    if (getIt.isRegistered<ChatRepository>()) getIt.unregister<ChatRepository>();
    if (getIt.isRegistered<FirebaseDatabase>()) getIt.unregister<FirebaseDatabase>();
    if (getIt.isRegistered<FirebaseAuth>()) getIt.unregister<FirebaseAuth>();

    getIt.registerSingleton<ChatRepository>(mockChatRepository);
    getIt.registerSingleton<FirebaseDatabase>(mockDb);
    getIt.registerSingleton<FirebaseAuth>(MockFirebaseAuth(mockUser: MockUser(uid: 'me')));
  });

  tearDown(() {
    pinnedStreamController.close();
  });

  Widget buildPage() {
    return MaterialApp(
      home: MultiBlocProvider(
        providers: [
          BlocProvider<ChatBloc>.value(value: mockChatBloc),
          BlocProvider<NetworkCubit>.value(value: mockNetworkCubit),
        ],
        child: const ChatListPage(currentUserId: 'me'),
      ),
    );
  }

  group('ChatListPage Tests', () {
    testWidgets('показывает CircularProgressIndicator при состоянии ChatLoading', (tester) async {
      when(() => mockChatBloc.state).thenReturn(ChatLoading());

      await tester.pumpWidget(buildPage());

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('показывает заглушку "У вас пока нет активных диалогов" если список пуст', (tester) async {
      when(() => mockChatBloc.state).thenReturn(const ChatLoaded(
        chats: [],
        filteredChats: [],
        searchQuery: '',
      ));

      await tester.pumpWidget(buildPage());

      expect(find.text('У вас пока нет активных диалогов'), findsOneWidget);
      expect(find.text('Начать переписку'), findsOneWidget);
    });

    testWidgets('показывает ошибку и кнопку "Повторить попытку" при ChatError', (tester) async {
      when(() => mockChatBloc.state).thenReturn(const ChatError('Ошибка соединения'));

      await tester.pumpWidget(buildPage());

      expect(find.text('Ошибка соединения'), findsOneWidget);
      expect(find.text('Повторить попытку'), findsOneWidget);

      await tester.tap(find.text('Повторить попытку'));
      await tester.pump();

      verify(() => mockChatBloc.add(const SubscribeToChat('me'))).called(greaterThanOrEqualTo(1));
    });

    testWidgets('ввод текста в поле поиска диспатчит событие SearchChats', (tester) async {
      when(() => mockChatBloc.state).thenReturn(const ChatLoaded(
        chats: [],
        filteredChats: [],
        searchQuery: '',
      ));

      await tester.pumpWidget(buildPage());

      await tester.enterText(find.byType(TextField), 'Мария');
      await tester.pump();

      verify(() => mockChatBloc.add(const SearchChats('Мария'))).called(1);
    });
  });
}