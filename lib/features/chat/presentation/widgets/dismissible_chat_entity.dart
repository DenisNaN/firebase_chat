import 'package:chat_with_firebase/features/chat/domain/entities/chat_entity.dart';
import 'package:chat_with_firebase/features/chat/presentation/bloc/chat/chat_bloc.dart';
import 'package:chat_with_firebase/features/chat/presentation/bloc/chat/chat_event.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_slidable/flutter_slidable.dart';

class DismissibleChatEntity extends StatelessWidget {
  final ChatEntity chat;
  final Widget child;

  const DismissibleChatEntity({
    super.key,
    required this.chat,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Slidable(
      key: ValueKey(chat.id),

      // Настройка панели действий справа
      endActionPane: ActionPane(
        motion: const ScrollMotion(), // Выезжает плавно вместе со сдвигом
        extentRatio: 0.24, // Ширина кнопки: ~24% от ширины экрана (компактная, не на всю строку)

        // Самое главное: отключаем автоматическое удаление при перетягивании!
        // Теперь свайп ТОЛЬКО открывает кнопку. Если отпустить на полпути — спружинит обратно.
        dismissible: null,

        children: [
          CustomSlidableAction(
            onPressed: (ctx) async {
              // Удаление происходит ТОЛЬКО по нажатию на кнопку корзины
              final bool? confirmed = await showDialog<bool>(
                context: context,
                builder: (dialogCtx) => AlertDialog(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  title: const Text('Удалить чат?'),
                  content: Text(
                    'Вся переписка с "${chat.peerName}" будет удалена.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(dialogCtx).pop(false),
                      child: const Text('Отмена'),
                    ),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFFF3B30),
                      ),
                      onPressed: () => Navigator.of(dialogCtx).pop(true),
                      child: const Text('Удалить'),
                    ),
                  ],
                ),
              );

              if (confirmed == true && context.mounted) {
                context.read<ChatBloc>().add(DeleteChatRequested(chat.id));
              }
            },
            backgroundColor: const Color(0xFFFF3B30),
            foregroundColor: Colors.white,
            borderRadius: const BorderRadius.horizontal(left: Radius.circular(12)),
            child: const Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.delete_outline, size: 26),
                SizedBox(height: 4),
                Text(
                  'Удалить',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ],
      ),

      // Сама плитка диалога
      child: child,
    );
  }
}

// class DismissibleChatEntity extends StatelessWidget {
//   final ChatEntity chat;
//   final Widget child;
//
//   const DismissibleChatEntity({
//     super.key,
//     required this.chat,
//     required this.child,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     return Dismissible(
//       key: ValueKey(chat.id),
//       direction: DismissDirection.endToStart, // Сдвиг только справа налево
//       background: Container(
//         alignment: Alignment.centerRight,
//         padding: const EdgeInsets.symmetric(horizontal: 24),
//         color: Colors.redAccent,
//         child: const Row(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             Icon(Icons.delete_sweep_outlined, color: Colors.white, size: 26),
//             SizedBox(width: 8),
//             Text(
//               'Удалить',
//               style: TextStyle(
//                 color: Colors.white,
//                 fontWeight: FontWeight.bold,
//                 fontSize: 15,
//               ),
//             ),
//           ],
//         ),
//       ),
//       // Запрос подтверждения перед удалением
//       confirmDismiss: (direction) async {
//         return await showDialog<bool>(
//           context: context,
//           builder: (ctx) => AlertDialog(
//             shape: RoundedRectangleBorder(
//               borderRadius: BorderRadius.circular(16),
//             ),
//             title: const Text('Удалить чат?'),
//             content: Text(
//               'Вся переписка с "${chat.peerName}" будет безвозвратно удалена.',
//             ),
//             actions: [
//               TextButton(
//                 onPressed: () => Navigator.of(ctx).pop(false),
//                 child: const Text('Отмена'),
//               ),
//               FilledButton(
//                 style: FilledButton.styleFrom(
//                   backgroundColor: Colors.redAccent,
//                 ),
//                 onPressed: () => Navigator.of(ctx).pop(true),
//                 child: const Text('Удалить'),
//               ),
//             ],
//           ),
//         );
//       },
//       // Вызывается после подтверждения
//       onDismissed: (direction) {
//         context.read<InboxBloc>().add(DeleteChatRequested(chat.id));
//
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(
//             content: Text('Чат с "${chat.peerName}" удалён'),
//             duration: const Duration(seconds: 3),
//             behavior: SnackBarBehavior.floating,
//           ),
//         );
//       },
//       // Сама плитка чата
//       child: child,
//     );
//   }
// }
