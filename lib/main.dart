import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
// 1. ADD THIS IMPORT
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/services.dart';
import 'package:flutter_gemini/flutter_gemini.dart';
import 'package:provider/provider.dart';

import 'BusinessLogic/LatestItemProvider.dart';
import 'BusinessLogic/ProfileProvider.dart';
import 'BusinessLogic/nearby_lost_items_provider.dart';
import 'BusinessLogic/simillar_items_provider.dart';
import 'Theme/Theme.dart';
import 'UI/BottomNavigationBar.dart';
import 'UI/Login/Login.dart';

// 2. DEFINE BACKGROUND HANDLER (Must be top-level)
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // If you need to access Firebase services in the background, initialize them here
  await Firebase.initializeApp();
  print("Handling a background message: ${message.messageId}");
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ✅ Force Portrait Mode
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  await Firebase.initializeApp();

  // 3. REGISTER BACKGROUND HANDLER
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  // 2. Initialize App Check
  // Note: For development on emulators, change playIntegrity to debug
  // await FirebaseAppCheck.instance.activate(
  //   androidProvider: AndroidProvider.playIntegrity,
  //   appleProvider: AppleProvider.deviceCheck,
  // );

  await Gemini.init(apiKey: 'AIzaSyAyrlvqe1yLWGQQiXROY5mMEcAI3tkqgqg', enableDebugging: true);

  runApp(const MyApp());
}

// 4. CONVERTED TO STATEFULWIDGET TO HANDLE INIT LOGIC
class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {

  @override
  void initState() {
    super.initState();
    _setupFirebaseMessaging();
  }

  // 5. SETUP MESSAGING LOGIC
  void _setupFirebaseMessaging() async {
    FirebaseMessaging messaging = FirebaseMessaging.instance;

    // Request Permission (Critical for iOS/Android 13+)
    NotificationSettings settings = await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      print('User granted permission');

      // Get the token (useful for testing)
      String? token = await messaging.getToken();
      print("FCM Token: $token");

      // Listen to Foreground Messages
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        print('Got a message whilst in the foreground!');
        print('Message data: ${message.data}');

        if (message.notification != null) {
          print('Message also contained a notification: ${message.notification}');
          // You can show a local notification (SnackBar/Dialog) here if needed
        }
      });
    } else {
      print('User declined or has not accepted permission');
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => NearbyLostItemsProvider(),
        ),
        ChangeNotifierProvider(
          create: (_) => SimilarItemsProvider(),
        ),
        ChangeNotifierProvider(create: (_) => LatestItemProvider()),
        ChangeNotifierProvider(create: (_) => ProfileProvider()),
      ],
      child: MaterialApp(
        title: '',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: ThemeMode.system,
        home: StreamBuilder<User?>(
          stream: FirebaseAuth.instance.authStateChanges(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }

            if (snapshot.hasData) {
              return const BottomNavBar();
            }

            return LoginPage();
          },
        ),
      ),
    );
  }
}