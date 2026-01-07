import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_gemini/flutter_gemini.dart';
import 'package:provider/provider.dart';

import 'BusinessLogic/LatestItemProvider.dart';
import 'BusinessLogic/nearby_lost_items_provider.dart';
import 'BusinessLogic/simillar_items_provider.dart';
import 'Theme/Theme.dart';
import 'UI/BottomNavigationBar.dart';
import 'UI/Login/Login.dart';


void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  await Gemini.init(apiKey: 'AIzaSyAyrlvqe1yLWGQQiXROY5mMEcAI3tkqgqg', enableDebugging: true);
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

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
      ],
      child: MaterialApp(
        title: 'DashFind AI',
        debugShowCheckedModeBanner: false,

        // ✅ THEMES ADDED
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: ThemeMode.system, // auto light/dark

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
