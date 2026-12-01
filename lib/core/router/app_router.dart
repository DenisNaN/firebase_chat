import 'dart:async';

import 'package:chat_with_firebase/core/di/init_dependencies.dart';
import 'package:chat_with_firebase/core/navigation/page_transitions.dart';
import 'package:chat_with_firebase/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:chat_with_firebase/features/auth/presentation/bloc/auth_event.dart';
import 'package:chat_with_firebase/features/auth/presentation/bloc/auth_state.dart';
import 'package:chat_with_firebase/features/auth/presentation/pages/login_page.dart';
import 'package:chat_with_firebase/features/chat/domain/repositories/chat_repository.dart';
import 'package:chat_with_firebase/features/chat/presentation/pages/chat_info_page.dart';
import 'package:chat_with_firebase/features/chat/presentation/pages/chat_list_page.dart';
import 'package:chat_with_firebase/features/chat/presentation/pages/contact_picker_page.dart';
import 'package:chat_with_firebase/features/chat/presentation/pages/create_group_page.dart';
import 'package:chat_with_firebase/features/chat/presentation/pages/message_thread_page.dart';
import 'package:chat_with_firebase/features/profile/presentation/pages/profile_page.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>();

class AppRouter {
  final AuthBloc authBloc;

  AppRouter(this.authBloc);

  late final GoRouter appRouter = GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/',
    refreshListenable: GoRouterRefreshStream(authBloc.stream),
    redirect: (context, state) {
      final authState = authBloc.state;
      final bool isLoggedIn = authState is Authenticated;
      final bool isGoingToAuth = state.matchedLocation == '/login';

      if (!isLoggedIn && !isGoingToAuth) return '/login';
      if (isLoggedIn && isGoingToAuth) return '/';
      return null;
    },
    routes: [
      GoRoute(
        path: '/',
        name: 'inbox',
        builder: (context, state) {
          final user = getIt.get<FirebaseAuth>().currentUser;
          return ChatListPage(currentUserId: user?.uid ?? 'current_user_id');
        },
        routes: [
          GoRoute(
            path: 'contacts',
            name: 'newChat',
            pageBuilder: (context, state) {
              return buildSlideRightToLeftTransition(
                context: context,
                state: state,
                child: const ContactPickerPage(),
              );
            },
            routes: [
              GoRoute(
                path: 'createGroup',
                name: 'CreateGroup',
                pageBuilder: (context, state) {
                  return buildSlideRightToLeftTransition(
                    context: context,
                    state: state,
                    child: CreateGroupPage(
                      onCreateGroup:
                          ({required groupName, required memberUserIds}) {
                            return getIt.get<ChatRepository>().createGroupChat(
                              groupName: groupName,
                              memberUserIds: memberUserIds,
                            );
                          },
                    ),
                  );
                },
              ),
            ],
          ),
          GoRoute(
            path: 'thread/:chatId',
            name: 'thread',
            pageBuilder: (context, state) {
              final user = getIt.get<FirebaseAuth>().currentUser;
              final chatId = state.pathParameters['chatId']!;

              final peerId = state.uri.queryParameters['peerId'] ?? '';
              final peerName =
                  state.uri.queryParameters['peerName'] ?? 'Собеседник';
              final peerAvatar = state.uri.queryParameters['peerAvatar'] ?? '';

              final isGroup = state.uri.queryParameters['isGroup'] == 'true';
              final groupName = state.uri.queryParameters['groupName'] ?? '';
              final groupAvatar =
                  state.uri.queryParameters['groupAvatar'] ?? '';
              List<String> participants = [];
              final rawParticipants = state.uri.queryParameters['participants'];
              if (rawParticipants != null && rawParticipants.isNotEmpty) {
                participants = rawParticipants.split(',');
              }

              return buildSlideRightToLeftTransition(
                context: context,
                state: state,
                child: MessageThreadPage(
                  chatId: chatId,
                  peerName: peerName,
                  peerAvatar: peerAvatar,
                  peerId: peerId,
                  currentUserId: user?.uid ?? 'current_user_id',
                  isGroup: isGroup,
                  groupName: groupName,
                  groupAvatar: groupAvatar,
                  participants: participants,
                ),
              );
            },
            routes: [
              GoRoute(
                path: 'info',
                name: 'chatInfo',
                pageBuilder: (context, state) {
                  final chatId = state.pathParameters['chatId']!;
                  return buildSlideRightToLeftTransition(
                    context: context,
                    state: state,
                    child: ChatInfoPage(chatId: chatId),
                  );
                },
              ),
            ],
          ),
        ],
      ),
      GoRoute(path: '/login', builder: (context, state) => const LoginPage()),
      GoRoute(
        path: '/profile',
        name: 'profile',
        pageBuilder: (context, state) {
          context.read<AuthBloc>().add(AuthRefreshProfileRequested());
          return buildSlideRightToLeftTransition(
            context: context,
            state: state,
            child: const ProfilePage(),
          );
        },
      ),
    ],
  );
}

class GoRouterRefreshStream extends ChangeNotifier {
  late final StreamSubscription<dynamic> _subscription;

  GoRouterRefreshStream(Stream<dynamic> stream) {
    notifyListeners();
    _subscription = stream.asBroadcastStream().listen((_) => notifyListeners());
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
