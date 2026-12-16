import 'package:material_ui/material_ui.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:mindcare_mentalwellness/firebase_options.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'startup_screens.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    // Register background notification handler.
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    // FCM setup should not prevent the app from launching
    // if Google Play Services or token registration fails.
    try {
      await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      final token = await FirebaseMessaging.instance.getToken();
      debugPrint('FCM TOKEN: $token');

      FirebaseMessaging.instance.onTokenRefresh.listen((newToken) {
        debugPrint('New FCM TOKEN: $newToken');
      });

      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        debugPrint('Foreground notification received');
        debugPrint('Title: ${message.notification?.title}');
        debugPrint('Body: ${message.notification?.body}');
      });

      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
        debugPrint('Notification opened: ${message.data}');
      });

      final initialMessage = await FirebaseMessaging.instance
          .getInitialMessage();

      if (initialMessage != null) {
        debugPrint('App opened from notification: ${initialMessage.data}');
      }
    } catch (e) {
      debugPrint('FCM setup error: $e');
    }
  } catch (e) {
    throw Exception(e.toString());
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'MindCare – Mental Wellness',
      theme: ThemeData(
        primaryColor: const Color(0xFF6558A5),
        scaffoldBackgroundColor: const Color(0xFFF7F6FC),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6558A5),
          primary: const Color(0xFF6558A5),
        ),
      ),
      home: const StartupGate(),
    );
  }
}
