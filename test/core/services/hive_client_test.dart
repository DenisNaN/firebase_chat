import 'dart:io';

import 'package:chat_with_firebase/core/services/hive_client.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_test/hive_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late HiveClient client;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('hive_test_dir');

    // Мокаем вызов path_provider для getApplicationDocumentsDirectory
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
          (MethodCall methodCall) async {
        if (methodCall.method == 'getApplicationDocumentsDirectory') {
          return tempDir.path;
        }
        return null;
      },
    );
  });

  tearDownAll(() async {
    // Очищаем мок канала и удаляем временную папку
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      null,
    );
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  setUp(() async {
    await setUpTestHive();
    client = HiveClient();
    await client.init('test_box');
  });

  tearDown(() async {
    await client.clear();
    await client.close();
    await tearDownTestHive();
  });

  group('HiveClient', () {
    test('isInitialized возвращает true после init()', () {
      expect(client.isInitialized, isTrue);
    });

    test('выбрасывает StateError при попытке вызова методов без инициализации', () async {
      final uninitClient = HiveClient();
      expect(() => uninitClient.get('any'), throwsStateError);
      expect(() => uninitClient.put('any', 123), throwsStateError);
    });

    test('put и get корректно сохраняют и читают значение', () async {
      await client.put<String>('theme', 'dark');

      final value = client.get<String>('theme');
      expect(value, equals('dark'));
    });

    test('get возвращает defaultValue, если ключа нет', () {
      final value = client.get<int>('missing_key', defaultValue: 42);
      expect(value, equals(42));
    });

    test('containsKey возвращает корректный результат', () async {
      await client.put<bool>('flag', true);

      expect(client.containsKey('flag'), isTrue);
      expect(client.containsKey('non_existing'), isFalse);
    });

    test('add и getAll возвращают корректный список элементов', () async {
      await client.add<String>('Item 1');
      await client.add<String>('Item 2');

      final all = client.getAll<String>();
      expect(all, equals(['Item 1', 'Item 2']));
    });

    test('delete удаляет значение по ключу', () async {
      await client.put('to_delete', 'value');
      await client.delete('to_delete');

      expect(client.containsKey('to_delete'), isFalse);
      expect(client.get('to_delete'), isNull);
    });

    test('clear очищает все записи в боксе', () async {
      await client.put('k1', 'v1');
      await client.put('k2', 'v2');

      await client.clear();

      expect(client.getAll<String>(), isEmpty);
    });
  });
}