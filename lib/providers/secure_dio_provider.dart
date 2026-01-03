import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:dio/dio.dart';
import 'package:http_certificate_pinning/http_certificate_pinning.dart';
import 'package:flutter/foundation.dart';
import 'security_config_provider.dart';

part 'secure_dio_provider.g.dart';

@Riverpod(keepAlive: true)
Dio secureDio(Ref ref) {
  final dio = Dio();

  // Watch the security config.
  // If the config updates (e.g. via Remote Config), this provider rebuilds,
  // creating a new Dio instance with the new pins.
  final allowedShas = ref.watch(securityConfigProvider);

  // Add SSL Pinning Interceptor
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) async {
        // Skip pinning for non-https.
        // In PROD, you might want to block non-https entirely here too.
        if (!options.uri.scheme.startsWith('https')) {
          return handler.next(options);
        }

        try {
          // Verify URL matches our target
          const String urlToVerify = "https://shieldchat-9434d.web.app";

          if (options.uri.toString().startsWith(urlToVerify)) {
            // http_certificate_pinning checks if the server certificate chain
            // contains AT LEAST ONE of the fingerprints in allowedSHAFingerprints.
            // This natively handles the "Backup Pin" logic.
            final secure = await HttpCertificatePinning.check(
              serverURL: options.uri.toString(),
              headerHttp: options.headers.map(
                (k, v) => MapEntry(k, v.toString()),
              ),
              sha: SHA.SHA256,
              allowedSHAFingerprints: allowedShas,
              timeout: 50,
            );

            if (secure.contains("CONNECTION_SECURE")) {
              // Security Check Passed
              return handler.next(options);
            } else {
              throw DioException(
                requestOptions: options,
                error: "SSL Pinning Failed: Server certificate not recognized.",
                type: DioExceptionType.connectionError,
              );
            }
          }
          return handler.next(options);
        } catch (e) {
          debugPrint("🚨 SSL Pinning Critical Failure: $e");
          // Fail Safe: Block connection
          return handler.reject(
            DioException(
              requestOptions: options,
              error:
                  "Security Alert: Certificate verification failed. Potential MitM attack.",
              type: DioExceptionType.cancel,
            ),
          );
        }
      },
    ),
  );

  return dio;
}
