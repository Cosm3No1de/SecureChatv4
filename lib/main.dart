import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/foundation.dart'
    show kDebugMode, kIsWeb; // Added kIsWeb
import 'firebase_options.dart';
import 'package:flutter/services.dart';
import 'services/security_service.dart';
import 'screens/auth_screen.dart';
import 'services/biometric_service.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart'; // Security Cleanup

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Load Environment Variables (Secure Keys)
  await dotenv.load(fileName: ".env");

  // Initialize Firebase
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Initialize App Check to secure the app against abuse
  try {
    // Only activate if not already activated (though activate() is idempotent usually)
    await FirebaseAppCheck.instance.activate(
      // Web Provider: ReCaptcha Enterprise
      providerWeb: ReCaptchaEnterpriseProvider(
        '6LfOKTcsAAAAAPKcqlUWeZEeIC-MVKk-JvqtUwjo',
      ),
      // Android
      providerAndroid: kDebugMode
          ? const AndroidDebugProvider()
          : const AndroidPlayIntegrityProvider(),
      // iOS
      providerApple: kDebugMode
          ? const AppleDebugProvider()
          : const AppleDeviceCheckProvider(),
    );
  } catch (e) {
    debugPrint(
      "⚠️ App Check initialization failed: $e. Proceeding without it.",
    );
  }

  // Initialize functionality to prevent screenshots/screen recording
  await SecurityService.enableSecureMode();

  runApp(const Cosm3SecureChatApp());
}

class Cosm3SecureChatApp extends StatefulWidget {
  const Cosm3SecureChatApp({super.key});

  @override
  State<Cosm3SecureChatApp> createState() => _Cosm3SecureChatAppState();
}

class _Cosm3SecureChatAppState extends State<Cosm3SecureChatApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Only check biometrics on mobile resume
    if (state == AppLifecycleState.resumed && !kIsWeb) {
      // Prevent loop if auth dialog is what caused the resume
      if (BiometricService.isAuthenticating) return;

      _checkBiometrics();
    }
  }

  Future<void> _checkBiometrics() async {
    final authenticated = await BiometricService.authenticate();
    if (!authenticated) {
      SystemNavigator.pop(); // Minimize/Exit if auth fails
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Cosm3SecureChat',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        primarySwatch: Colors.green,
        scaffoldBackgroundColor: Colors.black,
      ),
      // Set AuthScreen as the initial route
      home: const AuthScreen(),
    );
  }
}
