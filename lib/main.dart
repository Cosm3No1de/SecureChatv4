import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'firebase_options.dart';
import 'services/security_service.dart';
import 'services/integrity_service.dart';
import 'services/encryption_service.dart';
import 'screens/auth_screen.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

// Providers
import 'providers/app_lifecycle_provider.dart';
import 'providers/decoy_provider.dart';
import 'screens/calculator_screen.dart';

void main() async {
  // ... (rest of main function remains same)
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: ".env");
  // ... (Integrity, Encryption, Firebase, AppCheck, SecurityService)
  try {
    final isSafe = await IntegrityService.checkSystemIntegrity();
    if (!isSafe) {
      runApp(const UnsafeDeviceApp());
      return;
    }
    await EncryptionService.init();
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    try {
      await FirebaseAppCheck.instance.activate(
        providerWeb: ReCaptchaEnterpriseProvider(
          '6LfOKTcsAAAAAPKcqlUWeZEeIC-MVKk-JvqtUwjo',
        ),
        providerAndroid: kDebugMode
            ? const AndroidDebugProvider()
            : const AndroidPlayIntegrityProvider(),
        providerApple: kDebugMode
            ? const AppleDebugProvider()
            : const AppleDeviceCheckProvider(),
      );
    } catch (e) {
      debugPrint("⚠️ App Check initialization failed: $e");
    }
    await SecurityService.enableSecureMode();
    runApp(const ProviderScope(child: Cosm3SecureChatApp()));
  } catch (e, stack) {
    debugPrint("🔥 FATAL INITIALIZATION ERROR: $e\n$stack");
    runApp(
      MaterialApp(
        home: Scaffold(
          backgroundColor: Colors.red[900],
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Text(
                "Error Fatal de Inicio:\n$e",
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class UnsafeDeviceApp extends StatelessWidget {
  const UnsafeDeviceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(30.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.security, size: 80, color: Colors.red),
                const SizedBox(height: 20),
                const Text(
                  "SEGURIDAD COMPROMETIDA",
                  style: TextStyle(
                    color: Colors.red,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                const Text(
                  "No podemos ejecutar Cosm3 en un dispositivo 'Rooted' o Jailbroken por razones de seguridad.",
                  style: TextStyle(color: Colors.white70),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class Cosm3SecureChatApp extends ConsumerWidget {
  const Cosm3SecureChatApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(appLifecycleProvider);

    // Watch Decoy State
    final isLocked = ref.watch(decoyControllerProvider);

    return MaterialApp(
      title: 'Cosm3SecureChat',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        primarySwatch: Colors.green,
        scaffoldBackgroundColor: Colors.black,
      ),
      // Decoy Mode Logic
      home: isLocked ? const CalculatorScreen() : const AuthScreen(),
    );
  }
}
