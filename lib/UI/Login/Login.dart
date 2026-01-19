import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../../Utils/Countries.dart';
import '../BottomNavigationBar.dart';
import 'OtpScreen.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  final PageController _pageController = PageController();

  bool _isSendingOtp = false;
  int _currentPage = 0;

  late Country selectedCountry;
  List<Country> filteredCountries = [];

  final List<Map<String, String>> onboardingSlides = [
    {
      "image":
      "https://firebasestorage.googleapis.com/v0/b/dashfind-51c9b.firebasestorage.app/o/onboarding%2Flostit%20.gif?alt=media&token=e8512744-ff0c-47ef-aae8-fbf5b9d5e8c7",
      "title": "Find Lost Items",
      "desc": "Easily recover lost personal items in your city.",
    },
    {
      "image":
      "https://firebasestorage.googleapis.com/v0/b/dashfind-51c9b.firebasestorage.app/o/onboarding%2Fgiphy%20(5).gif?alt=media&token=c5a80c9f-4cf6-431a-999c-4287329af534",
      "title": "AI-Powered Matching",
      "desc": "Smart detection connects missing items with owners.",
    },
    {
      "image":
      "https://firebasestorage.googleapis.com/v0/b/dashfind-51c9b.firebasestorage.app/o/onboarding%2Fgiphy%20(6).gif?alt=media&token=d8f5695b-ef82-4a6c-841c-6474926abe81",
      "title": "Community Driven",
      "desc": "Help others by reporting items you find.",
    },
  ];

  @override
  void initState() {
    super.initState();
    selectedCountry = allCountries.first;
    filteredCountries = allCountries;
    _autoLogin();
  }

  void _autoLogin() {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      Navigator.pushReplacement(
        context,
        CupertinoPageRoute(builder: (_) => const BottomNavBar()),
      );
    }
  }

  // ---------------------- SEND OTP ----------------------
  Future<void> _sendOtpWithCountry(String fullPhone) async {
    setState(() {
      _isSendingOtp = true;
    });

    // 🔥 Force UI to paint the overlay before Firebase starts
    await Future.delayed(Duration(milliseconds: 120));
    WidgetsBinding.instance.addPostFrameCallback((_) {});


    try {
     // await FirebaseAuth.instance.setSettings(appVerificationDisabledForTesting: true);
      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: fullPhone,
        timeout: const Duration(seconds: 60),

        verificationCompleted: (cred) async {
          await FirebaseAuth.instance.signInWithCredential(cred);
          if (!mounted) return;

          Navigator.pushReplacement(
            context,
            CupertinoPageRoute(builder: (_) => const BottomNavBar()),
          );
        },

        verificationFailed: (e) {
          if (mounted) {
            setState(() => _isSendingOtp = false);
            ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(e.message ?? "Error")));
          }
        },

        codeSent: (id, _) async {
          // 🔥 guarantee loader actually appears first
          await Future.delayed(Duration(milliseconds: 500));

          if (!mounted) return;
          setState(() => _isSendingOtp = false);

          Navigator.push(
            context,
            CupertinoPageRoute(builder: (_) => OtpScreen(verificationId: id)),
          );
        },

        codeAutoRetrievalTimeout: (_) {},
      );
    } catch (e) {
      if (mounted) {
        setState(() => _isSendingOtp = false);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text("Error: $e")));
      }
    }
  }

  // ---------------------- SEARCHABLE PICKER ----------------------
  void _openCountryPicker() {
    showCupertinoModalPopup(
      context: context,
      builder: (ctx) {
        List<Country> localList = List.from(allCountries);

        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              height: MediaQuery.of(context).size.height * 0.65,
              color: Theme.of(context).colorScheme.surface,
              child: SafeArea(
                child: Column(
                  children: [
                    const SizedBox(height: 12),

                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: CupertinoSearchTextField(
                        onChanged: (value) {
                          setModalState(() {
                            localList = allCountries
                                .where((c) =>
                            c.name
                                .toLowerCase()
                                .contains(value.toLowerCase()) ||
                                c.code.contains(value))
                                .toList();
                          });
                        },
                      ),
                    ),

                    const SizedBox(height: 12),

                    Expanded(
                      child: CupertinoScrollbar(
                        child: ListView.builder(
                          itemCount: localList.length,
                          itemBuilder: (_, index) {
                            final c = localList[index];

                            return CupertinoButton(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 10),
                              onPressed: () {
                                setState(() {
                                  selectedCountry = c;
                                  _phoneController.clear();
                                });
                                Navigator.pop(context);
                              },
                              child: Row(
                                children: [
                                  Text(c.flag, style: const TextStyle(fontSize: 26)),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      c.name,
                                      style: const TextStyle(fontSize: 17),
                                    ),
                                  ),
                                  Text(
                                    c.code,
                                    style: TextStyle(
                                      color:
                                      Theme.of(context).colorScheme.primary,
                                      fontSize: 17,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // ---------------------- LOADING OVERLAY ----------------------
  Widget _loadingOverlay() {
    return Container(
      color: Colors.black.withOpacity(0.28),
      child: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CupertinoActivityIndicator(radius: 14),
            SizedBox(height: 10),
            Text(
              "Sending OTP...",
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            )
          ],
        ),
      ),
    );
  }

  // ---------------------- UI ----------------------
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: scheme.background,
      resizeToAvoidBottomInset: true,

      body: Stack(
        children: [
          SafeArea(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  const SizedBox(height: 20),

                  // ---------------- LOGO ----------------
                  Center(
                    child: Image.asset(
                      "assets/images/onboardlogo.png",
                      height: 70,
                      color: Theme.of(context).brightness == Brightness.dark
                          ? Colors.white
                          : Colors.black,
                    ),
                  ),

                  const SizedBox(height: 12),

                  SizedBox(
                    height: MediaQuery.of(context).size.height * 0.33,
                    child: PageView.builder(
                      controller: _pageController,
                      itemCount: onboardingSlides.length,
                      onPageChanged: (i) => setState(() => _currentPage = i),
                      itemBuilder: (_, i) => _buildSlide(onboardingSlides[i]),
                    ),
                  ),

                  const SizedBox(height: 8),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      onboardingSlides.length,
                          (i) => AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        margin: const EdgeInsets.all(4),
                        height: 8,
                        width: _currentPage == i ? 22 : 8,
                        decoration: BoxDecoration(
                          color: _currentPage == i
                              ? scheme.primary
                              : scheme.primary.withOpacity(0.3),
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: scheme.surfaceVariant.withOpacity(0.4),
                      borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(26)),
                    ),
                    padding: const EdgeInsets.all(20),
                    child: _buildPhoneForm(),
                  ),
                ],
              ),
            ),
          ),

          // ---------------- OVERLAY LOADER ----------------
          if (_isSendingOtp) _loadingOverlay(),
        ],
      ),
    );
  }

  // ---------------------- SLIDE WIDGET ----------------------
  Widget _buildSlide(Map<String, String> slide) {
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            height: 160,
            width: double.infinity,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: CachedNetworkImage(
                imageUrl: slide["image"]!,
                fit: BoxFit.cover,
                placeholder: (_, __) => Shimmer.fromColors(
                  baseColor: scheme.surfaceVariant.withOpacity(0.35),
                  highlightColor: scheme.surface,
                  child: Container(color: scheme.surfaceVariant),
                ),
              ),
            ),
          ),

          const SizedBox(height: 14),

          Text(
            slide["title"]!,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: scheme.onSurface,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            slide["desc"]!,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------- PHONE FORM ----------------------
  Widget _buildPhoneForm() {
    final scheme = Theme.of(context).colorScheme;

    return Form(
      key: _formKey,
      child: Column(
        children: [
          const SizedBox(height: 10),

          Text(
            "Continue with Phone",
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: scheme.onSurface,
            ),
          ),

          const SizedBox(height: 28),

          Row(
            children: [
              GestureDetector(
                onTap: _openCountryPicker,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  height: 58,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: scheme.outlineVariant),
                  ),
                  child: Row(
                    children: [
                      Text(selectedCountry.flag,
                          style: const TextStyle(fontSize: 22)),
                      const SizedBox(width: 8),
                      Text(selectedCountry.code,
                          style: const TextStyle(fontSize: 16)),
                      const Icon(Icons.keyboard_arrow_down),
                    ],
                  ),
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText:
                    "Phone (${selectedCountry.min}-${selectedCountry.max} digits)",
                    counterText: "",
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  validator: (v) {
                    if (v == null || v.isEmpty) return "Enter phone number";
                    if (v.length < selectedCountry.min) return "Too short";
                    if (v.length > selectedCountry.max) return "Too long";
                    return null;
                  },
                ),
              ),
            ],
          ),

          const SizedBox(height: 28),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isSendingOtp
                  ? null
                  : () {
                if (_formKey.currentState!.validate()) {
                  final phone =
                      "${selectedCountry.code}${_phoneController.text}";
                  _sendOtpWithCountry(phone);
                }
              },
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _isSendingOtp
                  ? const CircularProgressIndicator(
                  color: Colors.white, strokeWidth: 2)
                  : const Text("Send OTP"),
            ),
          ),
        ],
      ),
    );
  }
}
