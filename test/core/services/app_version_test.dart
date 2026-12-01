import 'package:chat_with_firebase/core/services/app_version.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('getAppVersion возвращает строку версии с префиксом "v"', () async {
    PackageInfo.setMockInitialValues(
      appName: 'ChatApp',
      packageName: 'com.example.chat',
      version: '1.2.3',
      buildNumber: '4',
      buildSignature: '',
    );

    final version = await getAppVersion();

    expect(version, equals('v1.2.3'));
  });
}