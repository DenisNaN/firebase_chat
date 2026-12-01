import 'package:bloc_test/bloc_test.dart';
import 'package:chat_with_firebase/features/contacts/domain/entities/contact_entity.dart';
import 'package:chat_with_firebase/features/contacts/domain/repositories/contacts_repository.dart';
import 'package:chat_with_firebase/features/contacts/presentation/bloc/contacts_bloc.dart';
import 'package:chat_with_firebase/features/contacts/presentation/bloc/contacts_event.dart';
import 'package:chat_with_firebase/features/contacts/presentation/bloc/contacts_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockContactsRepository extends Mock implements ContactsRepository {}
class FakeContactEntity extends Fake implements ContactEntity {}

void main() {
  late MockContactsRepository mockRepository;

  final tContact = ContactEntity(
    id: 'user_2',
    name: 'Иван Иванов',
    email: 'ivan@test.com',
  );

  setUpAll(() {
    registerFallbackValue(FakeContactEntity());
  });

  setUp(() {
    mockRepository = MockContactsRepository();
  });

  group('ContactsBloc', () {
    test('начальное состояние — ContactsLoading', () {
      final bloc = ContactsBloc(repository: mockRepository);
      expect(bloc.state, isA<ContactsLoading>());
      bloc.close();
    });

    blocTest<ContactsBloc, ContactsState>(
      'эмитит ContactsLoaded при успешной загрузке стрима контактов',
      build: () {
        when(() => mockRepository.getContactsStream('user_1'))
            .thenAnswer((_) => Stream.value([tContact]));
        return ContactsBloc(repository: mockRepository);
      },
      act: (bloc) => bloc.add(const LoadContacts('user_1')),
      expect: () => [
        isA<ContactsLoading>(),
        isA<ContactsLoaded>()
            .having((s) => s.allContacts.length, 'contacts count', 1)
            .having((s) => s.allContacts.first.name, 'name', 'Иван Иванов'),
      ],
    );

    blocTest<ContactsBloc, ContactsState>(
      'эмитит ChatCreatingInProgress и ChatReadyToOpen при SelectContact',
      build: () {
        when(() => mockRepository.getOrCreateDirectChat(
          currentUserId: any(named: 'currentUserId'),
          currentUserName: any(named: 'currentUserName'),
          currentUserAvatar: any(named: 'currentUserAvatar'),
          peer: any(named: 'peer'),
        )).thenAnswer((_) async => 'chat_123');
        return ContactsBloc(repository: mockRepository);
      },
      act: (bloc) => bloc.add(SelectContact(
        contact: tContact,
        currentUserId: 'user_1',
        currentUserName: 'Я',
        currentUserAvatar: '',
      )),
      expect: () => [
        isA<ChatCreatingInProgress>(),
        isA<ChatReadyToOpen>()
            .having((s) => s.chatId, 'chatId', 'chat_123')
            .having((s) => s.peerId, 'peerId', 'user_2'),
      ],
    );
  });
}