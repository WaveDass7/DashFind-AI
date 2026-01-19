import 'dart:ui';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';


import 'FindingNow/FindingDashBoard.dart';
import 'Home/CamActivity.dart';
import 'Login/CreateProfile.dart';
import 'FindingNow/Nearby.dart';
import 'Profile/Profile.dart';
import 'Connect/UserChat.dart';

class BottomNavBar extends StatefulWidget {
  const BottomNavBar({Key? key, this.page}) : super(key: key);
  final int? page;

  @override
  State<BottomNavBar> createState() => _BottomNavBarState();
}

class _BottomNavBarState extends State<BottomNavBar> {
  int _selectedIndex = 0;

  static final List<Widget> _widgetOptions = <Widget>[
    HomeActivity(),
    ChatListScreen(),
    SimilarItemsView(),
    Profile(),
  ];

  @override
  void initState() {
    super.initState();
    _checkIfSignedIn();
    _saveFcmToken();
    _selectedIndex = widget.page ?? 0;
  }

  Future<void> _saveFcmToken() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final messaging = FirebaseMessaging.instance;

    // 🔔 Request permission (important for iOS)
    await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    // 📲 Get FCM token
    final token = await messaging.getToken();
    if (token == null) return;

    final tokenRef = FirebaseFirestore.instance
        .collection('user_tokens')
        .doc(user.uid);

    await tokenRef.set({
      'uid': user.uid,
      'token': token,
      'platform': Theme.of(context).platform.name,
      'updated_at': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    // 🔁 Listen for token refresh (VERY IMPORTANT)
    FirebaseMessaging.instance.onTokenRefresh.listen((newToken) async {
      await tokenRef.update({
        'token': newToken,
        'updated_at': FieldValue.serverTimestamp(),
      });
    });
  }

  void _checkIfSignedIn() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final doc = await FirebaseFirestore.instance
        .collection('Users')
        .doc(user.uid)
        .get();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      if (!doc.exists) {
        Navigator.pushReplacement(
          context,
          CupertinoPageRoute(
            builder: (_) => const ProfileInfoScreen(),
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme
        .of(context)
        .colorScheme;
    final isDark = Theme
        .of(context)
        .brightness == Brightness.dark;

    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarColor: scheme.background,
        statusBarIconBrightness:
        isDark ? Brightness.light : Brightness.dark,
      ),
    );

    return  Scaffold(

      body: _widgetOptions.elementAt(
        _selectedIndex < _widgetOptions.length ? _selectedIndex : 0,
      ),

      bottomNavigationBar: SafeArea(
        top: false,
        child: ClipRRect(
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(22),
            topRight: Radius.circular(22),
          ),
          child: BottomNavigationBar(
            currentIndex: _selectedIndex,
            onTap: (index) {
              setState(() {
                _selectedIndex = index;
              });
            },

            backgroundColor: scheme.surface,
            elevation: 12,
            type: BottomNavigationBarType.fixed,

            selectedItemColor: scheme.primary,
            unselectedItemColor: scheme.onSurface.withOpacity(0.5),

            selectedIconTheme: IconThemeData(
              color: scheme.primary,
              size: 26,
            ),
            unselectedIconTheme: IconThemeData(
              color: scheme.onSurface.withOpacity(0.5),
              size: 24,
            ),

            showSelectedLabels: true,
            showUnselectedLabels: true,

            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.search_sharp),
                label: 'Home',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.chat_bubble),
                label: 'Connect',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.radar),
                label: 'Finding Now',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.person_outline),
                label: 'Profile',
              ),
            ],
          ),
        ),
      ),
    );
  }
}