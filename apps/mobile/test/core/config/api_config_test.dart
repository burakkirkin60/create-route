import 'package:create_route/core/config/api_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('uses the emulator host on Android when no override is set', () {
    expect(
      resolveApiBaseUrl(override: '', isAndroid: true),
      'http://10.0.2.2:3000',
    );
  });

  test('uses localhost on other platforms when no override is set', () {
    expect(
      resolveApiBaseUrl(override: '  ', isAndroid: false),
      'http://127.0.0.1:3000',
    );
  });

  test('uses the override without a trailing slash', () {
    expect(
      resolveApiBaseUrl(override: 'http://192.168.1.20:3000/', isAndroid: true),
      'http://192.168.1.20:3000',
    );
  });
}
