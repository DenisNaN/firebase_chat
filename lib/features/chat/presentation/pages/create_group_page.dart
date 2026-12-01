import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class CreateGroupPage extends StatefulWidget {
  final Future<String> Function({
  required String groupName,
  required List<String> memberUserIds,
  }) onCreateGroup;

  const CreateGroupPage({super.key, required this.onCreateGroup});

  @override
  State<CreateGroupPage> createState() => _CreateGroupPageState();
}

class _CreateGroupPageState extends State<CreateGroupPage> {
  final TextEditingController _nameController = TextEditingController();
  final Set<String> _selectedUserIds = {};
  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Введите название группы')),
      );
      return;
    }

    if (_selectedUserIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Выберите хотя бы одного участника')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final chatId = await widget.onCreateGroup(
        groupName: name,
        memberUserIds: _selectedUserIds.toList(),
      );

      if (!mounted) return;

      // Переходим сразу в созданный групповой чат
      context.goNamed(
        'thread',
        pathParameters: {'chatId': chatId},
        queryParameters: {
          'peerId': '',
          'peerName': name,
          'peerAvatar': '',
        },
      );
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка при создании: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Новая группа'),
        actions: [
          TextButton(
            onPressed: _isLoading ? null : _submit,
            child: _isLoading
                ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
                : const Text(
              'Создать',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Поле ввода названия и иконка группы
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                  child: const Icon(Icons.camera_alt_outlined, size: 28),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextField(
                    controller: _nameController,
                    maxLength: 40,
                    decoration: const InputDecoration(
                      hintText: 'Название группы',
                      counterText: '',
                      border: UnderlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Заголовок выбранных участников
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 6.0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'ВЫБЕРИТЕ УЧАСТНИКОВ (${_selectedUserIds.length})',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[600],
                ),
              ),
            ),
          ),
          const Divider(height: 1),

          // Список доступных пользователей
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance.collection('users').snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final docs = snapshot.data?.docs ?? [];
                // Исключаем текущего пользователя из списка выбора
                final users = docs.where((doc) => doc.id != currentUserId).toList();

                if (users.isEmpty) {
                  return const Center(child: Text('Нет контактов'));
                }

                return ListView.builder(
                  itemCount: users.length,
                  itemBuilder: (context, index) {
                    final userDoc = users[index];
                    final data = userDoc.data();
                    final uid = userDoc.id;
                    final name = data['displayName'] ?? data['name'] ?? 'Пользователь';
                    final phone = data['phone'] ?? data['email'] ?? '';
                    final avatar = data['photoUrl'] ?? data['avatar'] ?? '';

                    final isSelected = _selectedUserIds.contains(uid);

                    return CheckboxListTile(
                      value: isSelected,
                      onChanged: (bool? checked) {
                        setState(() {
                          if (checked == true) {
                            _selectedUserIds.add(uid);
                          } else {
                            _selectedUserIds.remove(uid);
                          }
                        });
                      },
                      secondary: CircleAvatar(
                        backgroundImage: avatar.isNotEmpty ? NetworkImage(avatar) : null,
                        child: avatar.isEmpty
                            ? Text(name.isNotEmpty ? name[0].toUpperCase() : '?')
                            : null,
                      ),
                      title: Text(name),
                      subtitle: phone.isNotEmpty ? Text(phone) : null,
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}