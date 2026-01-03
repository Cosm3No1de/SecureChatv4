import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:cosm3_secure_chat/providers/security_config_provider.dart';
import 'package:cosm3_secure_chat/providers/secure_dio_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';
import 'package:mocktail/mocktail.dart';

// Mock Dio Adapter to prevent actual network calls during tests
class MockHttpClientAdapter extends Mock implements HttpClientAdapter {}

// Constants
const String validUrl = "https://shieldchat-9434d.web.app/api/test";
const String otherUrl = "https://example.com/api";
const String validFingerprint =
    "D9:E2:31:39:84:99:E0:2E:35:30:B0:4C:01:5B:8C:72:99:3B:DB:AB:FA:16:03:73:6C:67:F7:44:FA:06:37:00";
const String backupFingerprint =
    "00:00:00:00:00:00:00:00:00:00:00:00:00:00:00:00:00:00:00:00:00:00:00:00:00:00:00:00:00:00:00:00";
const String invalidFingerprint =
    "AA:BB:CC:DD:EE:FF:00:11:22:33:44:55:66:77:88:99:AA:BB:CC:DD:EE:FF:00:11:22:33:44:55:66:77";

class MockFailedSecurityConfig extends SecurityConfig {
  @override
  List<String> build() {
    return [invalidFingerprint];
  }
}

void main() {
  late ProviderContainer container;
  late MockHttpClientAdapter mockAdapter;

  setUpAll(() {
    // Register fallback values for Mocktail if needed
    registerFallbackValue(RequestOptions(path: ''));
  });

  setUp(() {
    container = ProviderContainer();
    mockAdapter = MockHttpClientAdapter();

    // Mock the Platform Channel for http_certificate_pinning
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('http_certificate_pinning'), (
          MethodCall methodCall,
        ) async {
          if (methodCall.method == 'check') {
            final args = methodCall.arguments as Map;
            final String url = args['url'];
            final List<dynamic> allowed = args['fingerprints'];

            // Simulate server returning a specific certificate hash
            // For testing, we assume the "server" at validUrl ALWAYS provides 'validFingerprint'
            // In a real integration test, this would be actual network.
            // Here we mock the logic: Does the 'allowed' list contain the 'server's' fingerprint?

            String serverFingerprint = invalidFingerprint; // Default to unknown
            if (url.startsWith("https://shieldchat-9434d.web.app")) {
              serverFingerprint = validFingerprint;
            }

            if (allowed.contains(serverFingerprint)) {
              return "CONNECTION_SECURE";
            } else {
              return "CONNECTION_NOT_SECURE";
            }
          }
          return null;
        });
  });

  tearDown(() {
    container.dispose();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('http_certificate_pinning'),
          null,
        );
  });

  test('SecureDioProvider uses SecurityConfig fingerprints', () {
    final dio = container.read(secureDioProvider);
    final config = container.read(securityConfigProvider);

    expect(dio, isA<Dio>());
    expect(config, contains(validFingerprint));
    expect(config, contains(backupFingerprint));
  });

  test('Valid Fingerprint: Request should succeed', () async {
    final dio = container.read(secureDioProvider);
    dio.httpClientAdapter = mockAdapter;

    // We mock the adapter to return success, assuming the INTERCEPTOR allowed the request to pass through
    when(() => mockAdapter.fetch(any(), any(), any())).thenAnswer(
      (_) async => ResponseBody.fromString(
        '{"success": true}',
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      ),
    );

    final response = await dio.get(validUrl);

    expect(response.statusCode, 200);
    // Be sure the platform channel was called implies the interceptor ran.
  });

  test('Invalid Fingerprint Configuration: Request should fail', () async {
    // Here we override the SecurityConfig to NOT include the valid fingerprint
    // simulating a mismatch scenario (e.g. server rotated key but app didn't update)
    final modifiedContainer = ProviderContainer(
      overrides: [
        securityConfigProvider.overrideWith(() => MockFailedSecurityConfig()),
      ],
    );

    final dio = modifiedContainer.read(secureDioProvider);
    dio.httpClientAdapter = mockAdapter;

    // The interceptor should THROW before even reaching the adapter
    // so we don't strictly need to mock the adapter response, but good practice.

    expect(
      () async => await dio.get(validUrl),
      throwsA(
        isA<DioException>().having(
          (e) => e.error,
          'error message',
          contains('SSL Pinning Failed'),
        ),
      ),
    );

    modifiedContainer.dispose();
  });

  test(
    'Unsecured Domain: Request should pass through without pinning check',
    () async {
      final dio = container.read(secureDioProvider);
      dio.httpClientAdapter = mockAdapter;

      when(
        () => mockAdapter.fetch(any(), any(), any()),
      ).thenAnswer((_) async => ResponseBody.fromString('{"data": "ok"}', 200));

      // This URL does not match the 'urlToVerify' in the provider
      // So the interceptor should just pass it along without invoking the platform channel.
      final response = await dio.get(otherUrl);

      expect(response.statusCode, 200);
    },
  );

  test(
    'Backup Pins: If primary fails but backup matches (Rotated Cert Scenario)',
    () async {
      // Note: Our Mock Platform Channel logic above hardcoded the "Server" to return 'validFingerprint'.
      // To test backup pins, we need to simulate the SERVER presenting the backup fingerprint
      // and the CONFIG containing the backup fingerprint.

      // Let's modify the mock handler for this specific test or make it dynamic.
      // Easier approach: Update the mock handler inside the test.

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('http_certificate_pinning'),
            (MethodCall methodCall) async {
              if (methodCall.method == 'check') {
                final args = methodCall.arguments as Map;
                final List<dynamic> allowed = args['fingerprints'];

                // SCENARIO: server presents the BACKUP key now
                String serverFingerprint = backupFingerprint;

                if (allowed.contains(serverFingerprint)) {
                  return "CONNECTION_SECURE";
                } else {
                  return "CONNECTION_NOT_SECURE";
                }
              }
              return null;
            },
          );

      final dio = container.read(secureDioProvider);
      dio.httpClientAdapter = mockAdapter;

      when(() => mockAdapter.fetch(any(), any(), any())).thenAnswer(
        (_) async => ResponseBody.fromString('{"success": true}', 200),
      );

      // The config (default) contains both validFingerprint and backupFingerprint.
      // The server (mocked above) presents backupFingerprint.
      // Result: Secure.

      final response = await dio.get(validUrl);
      expect(response.statusCode, 200);
    },
  );
}
