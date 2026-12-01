import 'dart:async';
import 'package:hive_flutter/hive_flutter.dart';

/// Local database application client
class HiveClient {
  static const String _defaultBoxName = 'user_preferences';

  Box<dynamic>? _box;

  /// Проверка инициализации
  bool get isInitialized => _box != null && _box!.isOpen;

  Box<dynamic> get _safeBox {
    final box = _box;
    if (box == null || !box.isOpen) {
      throw StateError('HiveClient не инициализирован. Сначала вызовите init().');
    }
    return box;
  }

  /// Initialize the local database
  Future<void> init([String boxName = _defaultBoxName]) async {
    // 1. Инициализируем Flutter-адаптер (если еще не был инициализирован в main)
    await Hive.initFlutter();

    // 2. Открываем бокс безопасно
    if (Hive.isBoxOpen(boxName)) {
      _box = Hive.box(boxName);
    } else {
      _box = await Hive.openBox(boxName);
    }
  }

  /// Save a value by key
  Future<void> put<T>(String key, T value) async {
    await _safeBox.put(key, value);
  }

  /// Add a value with auto-increment index
  Future<int> add<T>(T value) async {
    return await _safeBox.add(value);
  }

  /// Get a value by key with safe cast
  T? get<T>(String key, {T? defaultValue}) {
    final dynamic rawValue = _safeBox.get(key, defaultValue: defaultValue);
    if (rawValue == null) return defaultValue;
    return rawValue as T?;
  }

  /// Get all values safely cast to list
  List<T> getAll<T>() {
    return _safeBox.values.whereType<T>().toList();
  }

  /// Check if key exists
  bool containsKey(String key) {
    return _safeBox.containsKey(key);
  }

  /// Delete single key
  Future<void> delete(String key) async {
    await _safeBox.delete(key);
  }

  /// Clear the local database
  Future<void> clear() async {
    await _safeBox.clear();
  }

  /// Close box on dispose
  Future<void> close() async {
    await _box?.close();
    _box = null;
  }
}