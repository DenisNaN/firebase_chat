import 'package:chat_with_firebase/core/di/init_dependencies.dart';
import 'package:chat_with_firebase/core/services/presence_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockFirebaseDatabase extends Mock implements FirebaseDatabase {}
class MockDatabaseReference extends Mock implements DatabaseReference {}
class MockOnDisconnect extends Mock implements OnDisconnect {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockFirebaseDatabase mockRealtimeDb;
  late MockDatabaseReference mockStatusRef;
  late MockOnDisconnect mockOnDisconnect;
  late FakeFirebaseFirestore fakeFirestore;
  late MockFirebaseAuth mockAuth;
  late PresenceService service;

  setUp(() {
    mockRealtimeDb = MockFirebaseDatabase();
    mockStatusRef = MockDatabaseReference();
    mockOnDisconnect = MockOnDisconnect();
    fakeFirestore = FakeFirebaseFirestore();
    mockAuth = MockFirebaseAuth(
      signedIn: true,
      mockUser: MockUser(uid: 'user_presence_1'),
    );

    service = PresenceService(
      realtimeDb: mockRealtimeDb,
      firestore: fakeFirestore,
      auth: mockAuth,
    );

    when(() => mockRealtimeDb.ref(any())).thenReturn(mockStatusRef);
    when(() => mockStatusRef.onDisconnect()).thenReturn(mockOnDisconnect);
    when(() => mockStatusRef.update(any())).thenAnswer((_) async {});
    when(() => mockOnDisconnect.set(any())).thenAnswer((_) async {});
    when(() => mockOnDisconnect.cancel()).thenAnswer((_) async {});
    when(() => mockRealtimeDb.goOnline()).thenAnswer((_) async {});

    // Регистрируем моки в getIt
    if (getIt.isRegistered<FirebaseDatabase>()) getIt.unregister<FirebaseDatabase>();
    if (getIt.isRegistered<FirebaseFirestore>()) getIt.unregister<FirebaseFirestore>();
    if (getIt.isRegistered<FirebaseAuth>()) getIt.unregister<FirebaseAuth>();

    getIt.registerSingleton<FirebaseDatabase>(mockRealtimeDb);
    getIt.registerSingleton<FirebaseFirestore>(fakeFirestore);
    getIt.registerSingleton<FirebaseAuth>(mockAuth);
  });

  group('PresenceService', () {
    test('setOnline обновляет статус в RTDB и Firestore', () async {

      await service.setOnline();

      verify(() => mockStatusRef.update(any(that: containsPair('isOnline', true)))).called(1);

      final doc = await fakeFirestore.collection('users').doc('user_presence_1').get();
      expect(doc.exists, isTrue);
      expect(doc.data()?['isOnline'], isTrue);
    });

    test('setOffline обновляет статус в RTDB и Firestore на false', () async {

      await service.setOffline();

      // Захватываем фактический аргумент, переданный в update
      final captured = verify(() => mockStatusRef.update(captureAny())).captured;
      expect(captured, isNotEmpty);

      final data = captured.last as Map;
      expect(data['isOnline'], isFalse);

      final doc = await fakeFirestore.collection('users').doc('user_presence_1').get();
      expect(doc.exists, isTrue);
      expect(doc.data()?['isOnline'], isFalse);
    });

    test('didChangeAppLifecycleState переводит в offline при paused', () async {

      service.didChangeAppLifecycleState(AppLifecycleState.paused);
      await Future<void>.delayed(const Duration(milliseconds: 10));

      final doc = await fakeFirestore.collection('users').doc('user_presence_1').get();
      expect(doc.data()?['isOnline'], isFalse);
    });

    test('prepareSignOut отменяет onDisconnect и выставляет offline перед выходом', () async {

      await service.prepareSignOut();

      verify(() => mockStatusRef.update(any(that: containsPair('isOnline', false)))).called(1);

      final doc = await fakeFirestore.collection('users').doc('user_presence_1').get();
      expect(doc.data()?['isOnline'], isFalse);
    });
  });
}