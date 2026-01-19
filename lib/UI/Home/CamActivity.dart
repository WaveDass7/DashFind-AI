import 'dart:async';
import 'dart:io';
import 'dart:ui';
import 'package:camera/camera.dart';
import 'package:dashfindai/UI/Home/Found.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../BusinessLogic/ProfileProvider.dart';
import '../../Utils/DraggableSheet.dart';

import 'LostTabWidget.dart';
import 'WithPrompt.dart';
import 'ListLostItem.dart';

class HomeActivity extends StatefulWidget {
  const HomeActivity({Key? key}) : super(key: key);

  @override
  State<HomeActivity> createState() => _HomeActivityState();
}

class _HomeActivityState extends State<HomeActivity>
    with TickerProviderStateMixin {
  late PageController _pageController;
  int _selectedIndex = 0;

  List<CameraDescription> _cameras = [];
  CameraController? _controller;
  bool _isCameraInitialized = false;

  List<XFile> _capturedImages = [];
  bool _flashOn = false;

  double _minAvailableZoom = 1.0;
  double _maxAvailableZoom = 1.0;
  double _currentZoomLevel = 1.0;
  double _baseScale = 1.0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: 0);
     context.read<ProfileProvider>();
    _setupCameras();
  }

  Future<void> _setupCameras() async {
    try {
      _cameras = await availableCameras();
      if (_cameras.isNotEmpty) {
        _initCameraByDirection(CameraLensDirection.back);
      }
    } catch (e) {
      debugPrint("Error fetching cameras: $e");
    }
  }

  Future<void> _initCameraByDirection(CameraLensDirection direction) async {
    final cameraDescription = _cameras.firstWhere(
          (c) => c.lensDirection == direction,
      orElse: () => _cameras.first,
    );
    await _initController(cameraDescription);
  }

  Future<void> _initController(CameraDescription description) async {
    if (_controller != null) await _controller!.dispose();

    _controller = CameraController(
      description,
      ResolutionPreset.high,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.jpeg,
    );

    try {
      await _controller!.initialize();
      await _controller!.setFlashMode(FlashMode.off);

      _maxAvailableZoom = await _controller!.getMaxZoomLevel();
      _minAvailableZoom = await _controller!.getMinZoomLevel();

      if (mounted) {
        setState(() {
          _isCameraInitialized = true;
          _currentZoomLevel = 1.0;
          _flashOn = false;
        });
      }
    } catch (e) {
      debugPrint("Camera Init Error: $e");
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    _pageController.dispose();
    super.dispose();
  }

  void _toggleFlash() {
    setState(() {
      _flashOn = !_flashOn;
      _controller?.setFlashMode(
        _flashOn ? FlashMode.always : FlashMode.off,
      );
    });
  }

  Future<void> _takePicture() async {
    if (_controller == null || !_isCameraInitialized) return;

    try {
      final file = await _controller!.takePicture();
      HapticFeedback.mediumImpact();

      setState(() => _capturedImages.add(file));

      if (_capturedImages.length == 1) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:
            const Text("Great! Please capture at least one more angle."),
            backgroundColor:
            Theme.of(context).colorScheme.primary,
          ),
        );
      }
    } catch (e) {
      debugPrint("Capture Error: $e");
    }
  }

  void _removeImage(int index) {
    setState(() => _capturedImages.removeAt(index));
  }

  void _onNextPressed() {
    final files = _capturedImages.map((x) => File(x.path)).toList();
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => Found(images: files)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Row(
          children: [
            Image.asset(
              'assets/images/small_logo.png',
              height: 45,
              width: 45,
              color: scheme.onSurface.withOpacity(0.9),
            ),
            const SizedBox(width: 6),
            Text(
              "DashFind",
              style: TextStyle(fontSize: 23, color: scheme.onSurface),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.info_outline, color: scheme.onSurface),
            onPressed: () {
              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (_) => buildDraggableInfoSheet(),
              );
            },
          ),
          IconButton(
            icon: Icon(Icons.notifications, color: scheme.onSurface),
            onPressed: () {},
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const BouncingScrollPhysics(),
                onPageChanged: (i) => setState(() => _selectedIndex = i),
                children: [
                  _buildCameraTab(),
                  LostTabWidget(
                    onImageTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => ListLostItem()),
                      );
                    },
                    onPromptTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              MetadataGeneratorWidgetPrompt(),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            _buildBottomToggle(),
          ],
        ),
      ),
    );
  }

  // ================= CAMERA TAB (UNCHANGED UI) =================
  Widget _buildCameraTab() {
    if (!_isCameraInitialized || _controller == null) {
      return const Center(child: CupertinoActivityIndicator());
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: Stack(
          fit: StackFit.expand,
          children: [
            GestureDetector(
              behavior: HitTestBehavior.translucent,
              onHorizontalDragUpdate: (details) {
                try {
                  _pageController.position.moveTo(
                    _pageController.position.pixels - details.delta.dx,
                  );
                } catch (_) {}
              },
              onScaleStart: (_) => _baseScale = _currentZoomLevel,
              onScaleUpdate: (details) async {
                final scale = (_baseScale * details.scale)
                    .clamp(_minAvailableZoom, _maxAvailableZoom);
                await _controller!.setZoomLevel(scale);
                setState(() => _currentZoomLevel = scale);
              },
              child: CameraPreview(_controller!),
            ),

            // TOP BAR
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.black54, Colors.transparent],
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.5),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Found Something?",
                            style: TextStyle(
                                color: Colors.white, fontSize: 17,
                            fontWeight: FontWeight.bold),
                          ),
                          const Text(
                            "Click at least two pictures of the found item",
                            style: TextStyle(
                                color: Colors.white, fontSize: 10),
                          ),
                        ],
                      ),
                    ),
                    InkWell(
                      onTap: _toggleFlash,
                      child: CircleAvatar(
                        backgroundColor: Colors.black26,
                        child: Icon(
                          _flashOn
                              ? Icons.flash_on
                              : Icons.flash_off,
                          color:
                          _flashOn ? Colors.amber : Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // BOTTOM PANEL (CAPTURE BUTTON ETC — PRESERVED)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: _buildCameraBottomPanel(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCameraBottomPanel() {
    return ClipRRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          height: _capturedImages.isNotEmpty ? 220 : 150,
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.3),
            gradient: LinearGradient(
              begin: Alignment.bottomCenter,
              end: Alignment.topCenter,
              colors: [
                Colors.black.withOpacity(0.6),
                Colors.transparent,
              ],
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (_capturedImages.isNotEmpty)
                SizedBox(
                  height: 80,
                  child: ListView.separated(
                    padding:
                    const EdgeInsets.symmetric(horizontal: 20),
                    scrollDirection: Axis.horizontal,
                    itemCount: _capturedImages.length,
                    separatorBuilder: (_, __) =>
                    const SizedBox(width: 10),
                    itemBuilder: (_, i) {
                      return Stack(
                        children: [
                          Container(
                            width: 70,
                            height: 70,
                            decoration: BoxDecoration(
                              borderRadius:
                              BorderRadius.circular(12),
                              border: Border.all(
                                  color: Colors.white, width: 2),
                              image: DecorationImage(
                                image: FileImage(
                                  File(_capturedImages[i].path),
                                ),
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                          Positioned(
                            top: 0,
                            right: 0,
                            child: GestureDetector(
                              onTap: () => _removeImage(i),
                              child: const CircleAvatar(
                                radius: 10,
                                backgroundColor: Colors.red,
                                child: Icon(Icons.close,
                                    size: 12, color: Colors.white),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              Padding(
                padding:
                const EdgeInsets.symmetric(horizontal: 30, vertical: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const SizedBox(width: 45),
                    GestureDetector(
                      onTap: _takePicture,
                      child: Container(
                        width: 75,
                        height: 75,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border:
                          Border.all(color: Colors.white, width: 4),
                        ),
                        child: Container(
                          margin: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ),
                    if (_capturedImages.length >= 2)
                      InkWell(
                        onTap: _onNextPressed,
                        child: Container(
                          width: 50,
                          height: 50,
                          decoration: BoxDecoration(
                            color: Colors.blue,
                            borderRadius: BorderRadius.circular(25),
                          ),
                          child: const Icon(Icons.arrow_forward,
                              color: Colors.white),
                        ),
                      )
                    else
                      const SizedBox(width: 45),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ================= BOTTOM TOGGLE (THEMED) =================
  Widget _buildBottomToggle() {
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Container(
        height: 50,
        width: 300,
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: BorderRadius.circular(30),
          boxShadow: [
            BoxShadow(
              color: scheme.shadow.withOpacity(0.2),
              blurRadius: 10,
            )
          ],
        ),
        child: Stack(
          children: [
            AnimatedAlign(
              alignment: _selectedIndex == 0
                  ? Alignment.centerLeft
                  : Alignment.centerRight,
              duration: const Duration(milliseconds: 250),
              child: Container(
                width: 150,
                height: 50,
                decoration: BoxDecoration(
                  color: scheme.primary,
                  borderRadius: BorderRadius.circular(30),
                ),
              ),
            ),
            Row(
              children: [
                _toggleTab("Found", 0),
                _toggleTab("Lost", 1),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _toggleTab(String label, int index) {
    final scheme = Theme.of(context).colorScheme;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          _pageController.animateToPage(
            index,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
          );
        },
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: _selectedIndex == index
                  ? scheme.onPrimary
                  : scheme.onSurface.withOpacity(0.6),
            ),
          ),
        ),
      ),
    );
  }
}
