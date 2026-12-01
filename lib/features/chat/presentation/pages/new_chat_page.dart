import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class ContactItem {
  final String id;
  final String name;
  final String status;
  final String avatar;
  final bool isOnline;

  const ContactItem({
    required this.id,
    required this.name,
    required this.status,
    required this.avatar,
    required this.isOnline,
  });
}

class NewChatPage extends StatefulWidget {
  const NewChatPage({super.key});

  @override
  State<NewChatPage> createState() => _NewChatPageState();
}

class _NewChatPageState extends State<NewChatPage> {
  final List<ContactItem> _contacts = [
    const ContactItem(id: 'u1', name: 'Алексей Смирнов', status: 'В сети', avatar: '', isOnline: true),
    const ContactItem(id: 'u2', name: 'Анна Кузнецова', status: 'Был(а) недавно', avatar: '', isOnline: false),
    const ContactItem(id: 'u3', name: 'Борис Павлов', status: 'В сети', avatar: '', isOnline: true),
    const ContactItem(id: 'u4', name: 'Виктория Морозова', status: 'Работаю над проектом', avatar: '', isOnline: false),
    const ContactItem(id: 'u5', name: 'Дмитрий Соколов', status: 'В сети', avatar: '', isOnline: true),
  ];

  String _query = '';

  @override
  Widget build(BuildContext context) {
    final filtered = _contacts
        .where((c) => c.name.toLowerCase().contains(_query.toLowerCase()))
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Новый чат'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: SearchBar(
              hintText: 'Поиск контактов...',
              leading: const Icon(Icons.search),
              onChanged: (val) => setState(() => _query = val),
            ),
          ),
          ListTile(
            leading: const CircleAvatar(
              backgroundColor: Color(0xFF007AFF),
              child: Icon(Icons.group_add, color: Colors.white),
            ),
            title: const Text('Создать группу', style: TextStyle(fontWeight: FontWeight.w600)),
            onTap: () {
              // Логика создания группового чата
            },
          ),
          ListTile(
            leading: const CircleAvatar(
              backgroundColor: Colors.teal,
              child: Icon(Icons.lock, color: Colors.white),
            ),
            title: const Text('Новый секретный чат', style: TextStyle(fontWeight: FontWeight.w600)),
            onTap: () {},
          ),
          const Divider(),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Контакты',
                style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey),
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: filtered.length,
              itemBuilder: (context, index) {
                final contact = filtered[index];
                return ListTile(
                  leading: CircleAvatar(
                    child: Text(contact.name[0]),
                  ),
                  title: Text(contact.name, style: const TextStyle(fontWeight: FontWeight.w500)),
                  subtitle: Text(contact.status),
                  onTap: () {
                    // Создаем chatId на базе ID пользователей и переходим
                    final generatedChatId = "chat_${contact.id}";
                    context.replace(
                      '/thread/$generatedChatId?peerName=${Uri.encodeComponent(contact.name)}&peerAvatar=${Uri.encodeComponent(contact.avatar)}',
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