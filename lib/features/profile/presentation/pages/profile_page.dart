import 'package:chat_with_firebase/core/network/network_cubit.dart';
import 'package:chat_with_firebase/core/services/app_version.dart';
import 'package:chat_with_firebase/core/theme/theme_cubit.dart';
import 'package:chat_with_firebase/features/chat/presentation/widgets/offline_banner.dart';
import 'package:chat_with_firebase/features/profile/presentation/widgets/avatar_picker_widget.dart';
import 'package:chat_with_firebase/features/profile/presentation/widgets/battery_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_event.dart';
import '../../../auth/presentation/bloc/auth_state.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  void _showEditNameDialog(BuildContext context, String currentName) {
    final controller = TextEditingController(text: currentName);
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Изменить имя'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Ваше имя',
            hintText: 'Введите имя',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () {
              final newName = controller.text.trim();
              if (newName.isNotEmpty) {
                context.read<AuthBloc>().add(
                  AuthUpdateProfileRequested(displayName: newName),
                );
              }
              Navigator.of(dialogCtx).pop();
            },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
  }

  void _showEditAboutMeDialog(BuildContext context, String currentStatus) {
    final controller = TextEditingController(text: currentStatus);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Изменить о себе'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 70,
          decoration: const InputDecoration(
            labelText: 'О себе',
            hintText: 'Например: Занят, на встрече',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () {
              final newStatus = controller.text.trim();
              if (newStatus.isNotEmpty) {
                context.read<AuthBloc>().add(
                  AuthUpdateProfileRequested(status: newStatus),
                );
              }
              Navigator.of(ctx).pop();
            },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
  }

  void _showSignOutConfirmDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Выход из аккаунта'),
        content: const Text('Вы уверены, что хотите выйти из приложения?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: const Text('Отмена'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.of(dialogCtx).pop();
              // Отправляем событие выхода в AuthBloc
              context.read<AuthBloc>().add(AuthSignOutRequested());
            },
            child: const Text('Выйти'),
          ),
        ],
      ),
    );
  }

  void _showThemeDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return BlocBuilder<ThemeCubit, ThemeMode>(
          builder: (context, currentMode) {
            return SimpleDialog(
              title: const Text('Тема оформления'),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16.0,
                    vertical: 8.0,
                  ),
                  child: SegmentedButton<ThemeMode>(
                    // direction: Axis.vertical,
                    segments: const [
                      ButtonSegment<ThemeMode>(
                        value: ThemeMode.system,
                        icon: Icon(Icons.brightness_auto_outlined),
                      ),
                      ButtonSegment<ThemeMode>(
                        value: ThemeMode.light,
                        icon: Icon(Icons.light_mode_outlined),
                      ),
                      ButtonSegment<ThemeMode>(
                        value: ThemeMode.dark,
                        icon: Icon(Icons.dark_mode_outlined),
                      ),
                    ],
                    selected: {currentMode},
                    onSelectionChanged: (Set<ThemeMode> selection) {
                      context.read<ThemeCubit>().setTheme(selection.first);
                    },
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  String getNameTheme(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.system:
        return 'Системная';
      case ThemeMode.light:
        return 'Светлая';
      case ThemeMode.dark:
        return 'Темная';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Профиль'),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
        actions: [
          IconButton(
            tooltip: 'Настройки',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () {
              // Переход в настройки приложения
            },
          ),
        ],
      ),
      body: BlocConsumer<AuthBloc, AuthState>(
        listener: (context, state) {
          if (state is AuthError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: Colors.red,
              ),
            );
          }
        },
        builder: (context, state) {
          if (state is AuthLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state is! Authenticated) {
            return const Center(child: Text('Вы не авторизованы'));
          }

          final user = state.user;
          final displayName = user.displayName?.isNotEmpty == true
              ? user.displayName!
              : 'Пользователь';
          final email = user.email;
          final isUploading = state.isUploadingAvatar;
          final photoUrl = state.user.photoUrl;
          final avatarLetter = displayName.isNotEmpty
              ? displayName[0].toUpperCase()
              : 'U';
          final aboutMe = user.status;

          final isOffline =
              context.watch<NetworkCubit>().state == NetworkStatus.disconnected;

          return ListView(
            padding: EdgeInsets.only(
              left: 16,
              right: 16,
              top: 12,
              bottom: MediaQuery.of(context).padding.bottom,
            ),
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 12.0),
                child: OfflineBanner(),
              ),
              // Карточка с аватаром и основной информацией
              Center(
                child: Stack(
                  children: [AvatarPickerWidget(
                    currentPhotoUrl: photoUrl,
                    displayName: avatarLetter,
                    isUploading: isUploading,
                  ),
                    const Positioned(
                      bottom: 68,
                      left: 0,
                      child: BatteryBadge(),
                    ),
          ],
                ),
              ),
              const SizedBox(height: 14),

              // Имя пользователя и кнопка быстрого редактирования
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      displayName,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  if (!isOffline)
                    IconButton(
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      tooltip: 'Редактировать имя',
                      onPressed: () =>
                          _showEditNameDialog(context, displayName),
                    ),
                ],
              ),

              // Email
              Text(
                email,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),

              // Секция 1: Данные аккаунта
              _SectionHeader(title: 'Аккаунт'),
              Card(
                elevation: 0,
                color: theme.colorScheme.surfaceContainerHighest.withValues(
                  alpha: 0.4,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.badge_outlined),
                      title: const Text('UID пользователя'),
                      subtitle: Text(
                        user.uid,
                        style: const TextStyle(fontSize: 12),
                      ),
                      // trailing: Icon(Icons.eighteen_mp),
                      trailing: IconButton(
                        icon: const Icon(Icons.copy, size: 18),
                        style: IconButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed: () {
                          // Clipboard.setData(ClipboardData(text: user.uid));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('UID скопирован в буфер'),
                            ),
                          );
                        },
                      ),
                    ),
                    const Divider(height: 1, indent: 56),
                    ListTile(
                      leading: const Icon(Icons.alternate_email),
                      title: const Text('Email'),
                      subtitle: Text(email),
                      trailing: const Icon(
                        Icons.verified,
                        color: Colors.blue,
                        size: 18,
                      ),
                    ),
                    const Divider(height: 1, indent: 56),
                    ListTile(
                      leading: const Icon(Icons.chat_bubble_outline),
                      title: const Text('О себе'),
                      subtitle: Text(aboutMe ?? 'Доступен для сообщений'),
                      trailing: isOffline ? null : const Icon(Icons.chevron_right),
                      onTap: isOffline ? null : () {
                        _showEditAboutMeDialog(
                          context,
                          aboutMe ?? 'Доступен для сообщений',
                        );
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Секция 2: Настройки и медиа
              _SectionHeader(title: 'Настройки приложения'),
              Card(
                elevation: 0,
                color: theme.colorScheme.surfaceContainerHighest.withValues(
                  alpha: 0.4,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.notifications_none_rounded),
                      title: const Text('Уведомления и звуки'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {},
                    ),
                    const Divider(height: 1, indent: 56),
                    ListTile(
                      leading: const Icon(Icons.lock_outline_rounded),
                      title: const Text('Конфиденциальность и безопасность'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {},
                    ),
                    const Divider(height: 1, indent: 56),
                    ListTile(
                      leading: const Icon(Icons.dark_mode_outlined),
                      title: const Text('Тема оформления'),
                      subtitle: Text(
                        getNameTheme(context.watch<ThemeCubit>().state),
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {
                        _showThemeDialog(context);
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              // Кнопка выхода (Разлогиниться)
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.redAccent,
                  side: const BorderSide(color: Colors.redAccent),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: isOffline ? null : () => _showSignOutConfirmDialog(context),
                icon: const Icon(Icons.logout_rounded),
                label: const Text(
                  'Выйти из аккаунта',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),

              const SizedBox(height: 12),

              // Версия приложения
              Center(
                child: FutureBuilder(
                  future: getAppVersion(),
                  builder: (context, asyncSnapshot) {
                    final version =
                        asyncSnapshot.data ?? 'номер версии не доступен';
                    return Text(
                      'Firebase Chat $version',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.grey,
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
            ],
          );
        },
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;

  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 8, bottom: 8),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleSmall
            ?.copyWith(color: Colors.grey[600], fontWeight: FontWeight.bold),
      ),
    );
  }
}
