import 'dart:io';

import 'package:chat_with_firebase/core/network/network_cubit.dart';
import 'package:chat_with_firebase/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:chat_with_firebase/features/auth/presentation/bloc/auth_event.dart';
import 'package:chat_with_firebase/features/auth/presentation/bloc/auth_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

class AvatarPickerWidget extends StatelessWidget {
  final String? currentPhotoUrl;
  final String displayName;
  final bool isUploading;

  const AvatarPickerWidget({
    super.key,
    required this.currentPhotoUrl,
    required this.displayName,
    required this.isUploading,
  });

  Future<void> _pickImage(BuildContext context, ImageSource source) async {
    Navigator.of(context).pop(); // Закрываем модальное окно выбора

    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(
      source: source,
      maxWidth: 512, // Сжимаем для аватара
      maxHeight: 512,
      imageQuality: 80, // Оптимальный баланс качества и веса
    );

    if (pickedFile != null && context.mounted) {
      final file = File(pickedFile.path);
      context.read<AuthBloc>().add(AuthUploadAvatarRequested(file));
    }
  }

  void _showSourceSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Сменить фото профиля',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined),
                title: const Text('Сделать снимок'),
                onTap: () => _pickImage(context, ImageSource.camera),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('Выбрать из галереи'),
                onTap: () => _pickImage(context, ImageSource.gallery),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final initialLetter = displayName.isNotEmpty
        ? displayName[0].toUpperCase()
        : 'U';
    final bool hasAvatar =
        currentPhotoUrl != null &&
        currentPhotoUrl!.trim().isNotEmpty &&
        currentPhotoUrl != '';
    final isOffline =
        context.watch<NetworkCubit>().state == NetworkStatus.disconnected;

    return Center(
      child: isUploading
          ? CircleAvatar(
              radius: 54,
              backgroundColor: theme.colorScheme.primaryContainer,
              child: CircularProgressIndicator(
                strokeWidth: 3,
                color: Colors.white,
              ),
            )
          : Stack(
              children: [
                CircleAvatar(
                  radius: 54,
                  backgroundColor: theme.colorScheme.primaryContainer,
                  backgroundImage:
                      (currentPhotoUrl != null && currentPhotoUrl!.isNotEmpty)
                      ? getAvatarImageProvider(currentPhotoUrl!)
                      : null,
                  onBackgroundImageError: hasAvatar
                      ? (exception, stackTrace) {
                          debugPrint('Ошибка загрузки аватарки: $exception');

                          // Защита от зацикливания: очищаем, только если в состоянии ещё есть непустой URL
                          final currentPhotoUrl =
                              context.read<AuthBloc>().state is Authenticated
                              ? (context.read<AuthBloc>().state
                                        as Authenticated)
                                    .user
                                    .photoUrl
                              : null;

                          if (currentPhotoUrl != null &&
                              currentPhotoUrl.isNotEmpty) {
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              context.read<AuthBloc>().add(
                                const AuthUpdateProfileRequested(photoUrl: ''),
                              );
                            });
                          }
                        }
                      : null,
                  child: !hasAvatar
                      ? Text(
                          initialLetter,
                          style: TextStyle(
                            fontSize: 42,
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.onPrimaryContainer,
                          ),
                        )
                      : null,
                ),
                Positioned(
                  bottom: 2,
                  right: 2,
                  child: Material(
                    color: isOffline ? Colors.grey : theme.colorScheme.primary,
                    shape: const CircleBorder(),
                    elevation: 3,
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => isOffline ? null : _showSourceSheet(context),
                      child: const Padding(
                        padding: EdgeInsets.all(8.0),
                        child: Icon(
                          Icons.camera_alt,
                          size: 20,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  ImageProvider? getAvatarImageProvider(String? pathOrUrl) {
    if (pathOrUrl == null || pathOrUrl.isEmpty) {
      return null;
    }
    if (pathOrUrl.startsWith('http://') || pathOrUrl.startsWith('https://')) {
      return NetworkImage(pathOrUrl);
    }
    return FileImage(File(pathOrUrl));
  }
}
