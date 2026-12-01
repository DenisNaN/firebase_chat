import 'dart:async';
import 'package:bloc_test/bloc_test.dart';
import 'package:chat_with_firebase/core/di/init_dependencies.dart';
import 'package:chat_with_firebase/core/network/network_cubit.dart';
import 'package:chat_with_firebase/core/router/app_router.dart';
import 'package:chat_with_firebase/features/auth/domain/entities/user_entity.dart';
import 'package:chat_with_firebase/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:chat_with_firebase/features/auth/presentation/bloc/auth_state.dart';
import 'package:chat_with_firebase/features/chat/domain/repositories/chat_repository.dart';
import 'package:chat_with_firebase/features/chat/presentation/bloc/chat/chat_bloc.dart';
import 'package:chat_with_firebase/features/chat/presentation/bloc/chat/chat_event.dart';
import 'package:chat_with_firebase/features/chat/presentation/bloc/chat/chat_state.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockAuthBloc extends Mock implements AuthBloc {}
class MockNetworkCubit extends MockCubit<NetworkStatus> implements NetworkCubit {}
class MockChatBloc extends MockBloc<ChatEvent, ChatState> implements ChatBloc {}
class MockChatRepository extends Mock implements ChatRepository {}

void main() {
  late MockAuthBloc mockAuthBloc;
  late StreamController<AuthState> authStateController;
  late MockNetworkCubit mockNetworkCubit;
  late MockChatBloc mockChatBloc;
  late MockChatRepository mockChatRepository;

  setUpAll(() {
    registerFallbackValue(SubscribeToChat(''));
  });

  setUp(() {
    mockAuthBloc = MockAuthBloc();
    mockNetworkCubit = MockNetworkCubit();
    authStateController = StreamController<AuthState>.broadcast();
    mockChatBloc = MockChatBloc();
    mockChatRepository = MockChatRepository();

    when(() => mockAuthBloc.stream).thenAnswer((_) => authStateController.stream);
    when(() => mockNetworkCubit.state).thenReturn(NetworkStatus.connected);
    when(() => mockChatBloc.state).thenReturn(ChatLoading());
    // Мок стрима закрепленных чатов для StreamBuilder в ChatListPage
    when(() => mockChatRepository.getPinnedChatIdsStream(any()))
        .thenAnswer((_) => Stream.value([]));

    // 1. Создаем мок Firebase Auth и регистрируем в GetIt
    final mockFirebaseAuth = MockFirebaseAuth(
      signedIn: true,
      mockUser: MockUser(uid: 'user_123', email: 'test@mail.com'),
    );

    if (getIt.isRegistered<FirebaseAuth>()) {
      getIt.unregister<FirebaseAuth>();
    }
    getIt.registerSingleton<FirebaseAuth>(mockFirebaseAuth);

    if (getIt.isRegistered<ChatRepository>()) {
      getIt.unregister<ChatRepository>();
    }
    getIt.registerSingleton<ChatRepository>(mockChatRepository);
  });

  tearDown(() {
    authStateController.close();
    // Очищаем регистрацию после каждого теста
    if (getIt.isRegistered<FirebaseAuth>()) {
      getIt.unregister<FirebaseAuth>();
    }
    if (getIt.isRegistered<ChatRepository>()) {
      getIt.unregister<ChatRepository>();
    }
  });

  Widget buildTestableWidget(AppRouter appRouter) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>.value(value: mockAuthBloc),
        BlocProvider<NetworkCubit>.value(value: mockNetworkCubit),
        BlocProvider<ChatBloc>.value(value: mockChatBloc),
      ],
      child: MaterialApp.router(
        routerConfig: appRouter.appRouter,
      ),
    );
  }

  group('AppRouter - Redirect guards', () {
    testWidgets('неавторизованный пользователь перенаправляется на /login при переходе на корень /', (tester) async {
      when(() => mockAuthBloc.state).thenReturn(Unauthenticated());

      final appRouter = AppRouter(mockAuthBloc);

      await tester.pumpWidget(buildTestableWidget(appRouter));
      await tester.pumpAndSettle();

      final currentUri = appRouter.appRouter.routeInformationProvider.value.uri.toString();
      expect(currentUri, equals('/login'));
    });

    testWidgets('авторизованный пользователь перенаправляется с /login на корень /', (tester) async {
      final user = UserEntity(uid: '123', email: 'test@mail.com');
      when(() => mockAuthBloc.state).thenReturn(Authenticated(user));
      when(() => mockChatBloc.state).thenReturn(const ChatLoaded(chats: [], filteredChats: []));

      final appRouter = AppRouter(mockAuthBloc);

      await tester.pumpWidget(buildTestableWidget(appRouter));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      // Пробуем перейти на страницу авторизации
      appRouter.appRouter.go('/login');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      final currentUri = appRouter.appRouter.routeInformationProvider.value.uri.toString();
      expect(currentUri, equals('/'));
    });
  });

  group('GoRouterRefreshStream', () {
    test('уведомляет слушателей при новом событии в стриме', () async {
      final controller = StreamController<int>();
      final refreshStream = GoRouterRefreshStream(controller.stream);

      var notified = false;
      refreshStream.addListener(() {
        notified = true;
      });

      controller.add(1);
      await Future<void>.delayed(const Duration(milliseconds: 10));

      expect(notified, isTrue);

      refreshStream.dispose();
      await controller.close();
    });
  });
}