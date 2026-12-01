import 'package:chat_with_firebase/core/theme/theme_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ThemeCubit', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('начальное состояние — ThemeMode.system', () {
      final cubit = ThemeCubit();
      expect(cubit.state, equals(ThemeMode.system));
      cubit.close();
    });

    test('загружает сохраненную темную тему из SharedPreferences при старте', () async {
      SharedPreferences.setMockInitialValues({'selected_theme_mode': 'dark'});

      final cubit = ThemeCubit();
      // Ждём завершения асинхронного вызова _loadTheme()
      await Future<void>.delayed(const Duration(milliseconds: 10));

      expect(cubit.state, equals(ThemeMode.dark));
      cubit.close();
    });

    test('загружает сохраненную светлую тему из SharedPreferences при старте', () async {
      SharedPreferences.setMockInitialValues({'selected_theme_mode': 'light'});

      final cubit = ThemeCubit();
      await Future<void>.delayed(const Duration(milliseconds: 10));

      expect(cubit.state, equals(ThemeMode.light));
      cubit.close();
    });

    test('setTheme меняет состояние и сохраняет ключ в SharedPreferences', () async {
      final cubit = ThemeCubit();
      await cubit.setTheme(ThemeMode.dark);

      expect(cubit.state, equals(ThemeMode.dark));

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('selected_theme_mode'), equals('dark'));
      cubit.close();
    });

    test('toggleTheme(true) переключает тему на dark', () async {
      final cubit = ThemeCubit();
      await cubit.toggleTheme(true);

      expect(cubit.state, equals(ThemeMode.dark));
      cubit.close();
    });

    test('toggleTheme(false) переключает тему на light', () async {
      final cubit = ThemeCubit();
      await cubit.toggleTheme(false);

      expect(cubit.state, equals(ThemeMode.light));
      cubit.close();
    });
  });
}