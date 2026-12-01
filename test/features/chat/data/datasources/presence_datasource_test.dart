import 'dart:async';
import 'package:chat_with_firebase/features/chat/data/datasources/presence_datasource.dart';
import 'package:chat_with_firebase/features/chat/domain/entities/user_presence.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockFirebaseDatabase extends Mock implements FirebaseDatabase {}
class MockDatabaseReference extends Mock implements DatabaseReference {}
class MockDatabaseEvent extends Mock implements DatabaseEvent {}
class MockDataSnapshot extends Mock implements DataSnapshot {}

void main() {
  late MockFirebaseDatabase mockDatabase;
  late MockDatabaseReference mockRef;
  late PresenceDataSource dataSource;
  late StreamController<DatabaseEvent> eventStreamController;

  setUp(() {
    mockDatabase = MockFirebaseDatabase();
    mockRef = MockDatabaseReference();
    eventStreamController = StreamController<DatabaseEvent>.broadcast();

    when(() => mockDatabase.ref(any())).thenReturn(mockRef);
    when(() => mockRef.onValue).thenAnswer((_) => eventStreamController.stream);

    dataSource = PresenceDataSource(database: mockDatabase);
  });

  tearDown(() {
    eventStreamController.close();
  });

  group('PresenceDataSource - getUserPresenceStream', () {
    test('обращается по правильному пути узла status/{userId}', () {
      dataSource.getUserPresenceStream('user_abc');
      verify(() => mockDatabase.ref('status/user_abc')).called(1);
    });

    test('возвращает UserPresence(isOnline: false), если snapshot.value равен null', () async {
      final mockEvent = MockDatabaseEvent();
      final mockSnapshot = MockDataSnapshot();

      when(() => mockSnapshot.value).thenReturn(null);
      when(() => mockEvent.snapshot).thenReturn(mockSnapshot);

      final stream = dataSource.getUserPresenceStream('user_123');

      final expectFuture = expectLater(
        stream,
        emits(predicate((presence) {
          presence as UserPresence;
          return presence.uid == 'user_123' &&
              presence.isOnline == false &&
              presence.lastSeen == null;

        })),
      );

      eventStreamController.add(mockEvent);
      await expectFuture;
    });

    test('корректно парсит статус онлайн и lastSeen timestamp', () async {
      final mockEvent = MockDatabaseEvent();
      final mockSnapshot = MockDataSnapshot();

      const timestampMillis = 1700000000000;
      final expectedDate = DateTime.fromMillisecondsSinceEpoch(timestampMillis);

      when(() => mockSnapshot.value).thenReturn({
        'isOnline': true,
        'lastSeen': timestampMillis,
      });
      when(() => mockEvent.snapshot).thenReturn(mockSnapshot);

      final stream = dataSource.getUserPresenceStream('user_online');

      final expectFuture = expectLater(
        stream,
        emits(predicate((presence) {
          presence as UserPresence;
          return presence.uid == 'user_online' &&
              presence.isOnline == true &&
              presence.lastSeen == expectedDate;
        })),
      );

      eventStreamController.add(mockEvent);
      await expectFuture;
    });

    test('корректно обрабатывает отсутствие поля lastSeen', () async {
      final mockEvent = MockDatabaseEvent();
      final mockSnapshot = MockDataSnapshot();

      when(() => mockSnapshot.value).thenReturn({
        'isOnline': false,
      });
      when(() => mockEvent.snapshot).thenReturn(mockSnapshot);

      final stream = dataSource.getUserPresenceStream('user_no_seen');

      final expectFuture = expectLater(
        stream,
        emits(predicate((presence) {
          presence as UserPresence;
          return presence.uid == 'user_no_seen' &&
              presence.isOnline == false &&
              presence.lastSeen == null;
        })),
      );

      eventStreamController.add(mockEvent);
      await expectFuture;
    });
  });
}