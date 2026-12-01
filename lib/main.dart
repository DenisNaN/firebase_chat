import 'package:chat_with_firebase/core/network/network_cubit.dart';
import 'package:chat_with_firebase/core/services/messaging_service.dart';
import 'package:chat_with_firebase/core/theme/app_theme.dart';
import 'package:chat_with_firebase/core/theme/theme_cubit.dart';
import 'package:chat_with_firebase/features/auth/domain/repositories/auth_repository.dart';
import 'package:chat_with_firebase/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:chat_with_firebase/features/chat/domain/repositories/chat_repository.dart';
import 'package:chat_with_firebase/features/chat/presentation/bloc/chat/chat_bloc.dart';
import 'package:chat_with_firebase/features/contacts/presentation/bloc/contacts_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/di/init_dependencies.dart';
import 'core/router/app_router.dart';
import 'features/chat/presentation/bloc/thread/message_thread_bloc.dart';
import 'features/contacts/domain/repositories/contacts_repository.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initDependencies();
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<AuthRepository>.value(
          value: getIt.get<AuthRepository>(),
        ),
        RepositoryProvider<ChatRepository>.value(
          value: getIt.get<ChatRepository>(),
        ),
        RepositoryProvider<ContactsRepository>.value(
          value: getIt.get<ContactsRepository>(),
        ),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (context) =>
                AuthBloc(authRepository: getIt.get<AuthRepository>()),
          ),
          BlocProvider<ChatBloc>(
            create: (context) =>
                ChatBloc(repository: getIt.get<ChatRepository>()),
          ),
          BlocProvider(
            create: (_) =>
                MessageThreadBloc(repository: getIt.get<ChatRepository>()),
          ),
          BlocProvider<ContactsBloc>(
            create: (_) =>
                ContactsBloc(repository: getIt.get<ContactsRepository>()),
          ),
          BlocProvider<ThemeCubit>(create: (_) => ThemeCubit()),
          BlocProvider<NetworkCubit>(create: (_) => NetworkCubit()),
        ],
        child: FirebaseChat(),
      ),
    );
  }
}

class FirebaseChat extends StatefulWidget {
  const FirebaseChat({super.key});

  @override
  State<FirebaseChat> createState() => _FirebaseChatState();
}

class _FirebaseChatState extends State<FirebaseChat> {
  late final AppRouter _appRouter;

  @override
  void initState() {
    super.initState();
    _appRouter = AppRouter(context.read<AuthBloc>());
    initMessaging(_appRouter);
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ThemeCubit, ThemeMode>(
      builder: (context, themeMode) {
        return MaterialApp.router(
          title: 'Firebase Clean Chat',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeMode,
          routerConfig: _appRouter.appRouter,
        );
      },
    );
  }
}
