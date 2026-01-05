import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_gemini/flutter_gemini.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:permission_handler/permission_handler.dart';

// ------------------------------------------------------------------
// COMPONENT: PULSING MIC INDICATOR (Gemini Style)
// ------------------------------------------------------------------
class VoicePulseIndicator extends StatefulWidget {
  final bool isListening;
  const VoicePulseIndicator({super.key, required this.isListening});

  @override
  State<VoicePulseIndicator> createState() => _VoicePulseIndicatorState();
}

class _VoicePulseIndicatorState extends State<VoicePulseIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isListening) {
      return Container(
        width: 80,
        height: 80,
        decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.grey.shade300),
        child: const Icon(Icons.mic_none, color: Colors.white, size: 40),
      );
    }
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 80 + (40 * _controller.value),
              height: 80 + (40 * _controller.value),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.blue.withOpacity(0.3 * (1 - _controller.value)),
              ),
            ),
            Container(
              width: 80,
              height: 80,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(colors: [Colors.blue, Colors.purple]),
              ),
              child: const Icon(Icons.mic, color: Colors.white, size: 40),
            ),
          ],
        );
      },
    );
  }
}

// ------------------------------------------------------------------
// MAIN WIDGET
// ------------------------------------------------------------------
class MetadataGeneratorWidgetPrompt extends StatefulWidget {
  const MetadataGeneratorWidgetPrompt({super.key});

  @override
  State<MetadataGeneratorWidgetPrompt> createState() => _MetadataGeneratorWidgetPromptState();
}

class _MetadataGeneratorWidgetPromptState extends State<MetadataGeneratorWidgetPrompt> {
  final TextEditingController _descriptionController = TextEditingController();
  final stt.SpeechToText _speech = stt.SpeechToText();

  bool _isLoading = false;
  Map<String, dynamic>? _pendingMetadata;

  // Persistence Variables
  String _previousTranscript = "";
  String _currentSessionWords = "";
  bool _isListeningByUser = false;

  @override
  void initState() {
    super.initState();
    Gemini.init(apiKey: 'YOUR_API_KEY');
  }

  // ------------------------------------------------------------------
  // RESTART LOGIC (The "Persistence Loop")
  // ------------------------------------------------------------------
  void _restartListening() {
    if (!_isListeningByUser) return;

    // Buffer the text so far before restarting the mic
    _previousTranscript = ("$_previousTranscript $_currentSessionWords").trim();
    _currentSessionWords = "";

    _startListeningInternal();
  }

  void _startListeningInternal() async {
    await _speech.listen(
      onResult: (result) {
        setState(() {
          _currentSessionWords = result.recognizedWords;
        });
      },
      listenMode: stt.ListenMode.dictation,
      onDevice: true, // Fixed: Placed correctly inside listen()
      partialResults: true,
      pauseFor: const Duration(seconds: 30),
      listenFor: const Duration(minutes: 20),
      cancelOnError: false,
    );
  }

  void _showVoiceSearch() async {
    var status = await Permission.microphone.request();
    if (!status.isGranted) return;

    _previousTranscript = _descriptionController.text;
    _currentSessionWords = "";
    _isListeningByUser = true;

    await _speech.initialize(
      onStatus: (status) {
        debugPrint("STT Status: $status");
        // If system stops but User didn't click "Stop", auto-restart
        if ((status == 'done' || status == 'notListening') && _isListeningByUser) {
          _restartListening();
        }
      },
      onError: (val) => debugPrint("STT Error: $val"),
    );

    _startListeningInternal();

    showModalBottomSheet(
      context: context,
      isDismissible: false,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
      builder: (context) {
        return StatefulBuilder(builder: (context, setModalState) {
          return Container(
            height: MediaQuery.of(context).size.height * 0.6,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            child: Column(
              children: [
                Text(
                  _isListeningByUser ? "Gemini is listening..." : "Recording Paused",
                  style: TextStyle(color: _isListeningByUser ? Colors.blue : Colors.grey, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 30),

                Expanded(
                  child: SingleChildScrollView(
                    child: SizedBox(
                      width: double.infinity,
                      child: Text(
                        ("$_previousTranscript $_currentSessionWords").trim().isEmpty
                            ? "Start speaking about the item..."
                            : ("$_previousTranscript $_currentSessionWords").trim(),
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 20, height: 1.5),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 20),
                VoicePulseIndicator(isListening: _isListeningByUser),
                const SizedBox(height: 40),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.refresh, color: Colors.grey),
                      onPressed: () {
                        setModalState(() {
                          _previousTranscript = "";
                          _currentSessionWords = "";
                        });
                      },
                    ),
                    GestureDetector(
                      onTap: () {
                        setModalState(() {
                          if (_isListeningByUser) {
                            _isListeningByUser = false;
                            _speech.stop();
                          } else {
                            _isListeningByUser = true;
                            _startListeningInternal();
                          }
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                            color: _isListeningByUser ? Colors.black : Colors.red,
                            shape: BoxShape.circle
                        ),
                        child: Icon(_isListeningByUser ? Icons.stop : Icons.play_arrow, color: Colors.white, size: 32),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.check_circle, color: Colors.green, size: 35),
                      onPressed: () {
                        setState(() {
                          _isListeningByUser = false;
                          _speech.stop();
                          _descriptionController.text = ("$_previousTranscript $_currentSessionWords").trim();
                        });
                        Navigator.pop(context);
                      },
                    ),
                  ],
                ),
              ],
            ),
          );
        });
      },
    ).then((_) {
      _isListeningByUser = false;
      _speech.stop();
    });
  }

  // ------------------------------------------------------------------
  // GEMINI ANALYSIS & UI
  // ------------------------------------------------------------------
  Future<void> _generateMetadata() async {
    if (_descriptionController.text.trim().isEmpty) return;
    setState(() => _isLoading = true);
    try {
      final prompt = '''
        Analyze this lost item description. Focus on: Brand, Colors, and Specific marks.
        Description: "${_descriptionController.text}"
        Return JSON format: {"summary": "string", "brand": "string", "color": "string", "marks": "string", "tags": []}
      ''';
      final response = await Gemini.instance.text(prompt);
      final raw = response?.output ?? "";
      final cleanJson = raw.substring(raw.indexOf('{'), raw.lastIndexOf('}') + 1);
      setState(() {
        _pendingMetadata = json.decode(cleanJson);
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Describe Your Item", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Container(
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: TextField(
                controller: _descriptionController,
                maxLines: 6,
                style: const TextStyle(fontSize: 17),
                decoration: InputDecoration(
                  hintText: "Found something? Tap the mic to describe it...",
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.all(20),
                  suffixIcon: Padding(
                    padding: const EdgeInsets.only(top: 80, right: 10),
                    child: IconButton(
                      icon: const Icon(Icons.mic, color: Colors.blueAccent, size: 30),
                      onPressed: _showVoiceSearch,
                    ),
                  ),
                ),
                onChanged: (_) => setState(() => _pendingMetadata = null),
              ),
            ),
            const SizedBox(height: 25),
            if (_pendingMetadata != null) _buildPreviewCard(),
            const SizedBox(height: 30),
            SizedBox(
              width: double.infinity,
              height: 60,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _pendingMetadata == null ? Colors.blueAccent : Colors.green,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                ),
                onPressed: _isLoading ? null : (_pendingMetadata == null ? _generateMetadata : _saveListing),
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : Text(
                  _pendingMetadata == null ? "Generate Metadata" : "Save Listing",
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPreviewCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.blue.shade50.withOpacity(0.5),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.blue.shade100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_pendingMetadata!['summary'], style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blue)),
          const Divider(height: 30),
          _row(Icons.label_outline, "Brand", _pendingMetadata!['brand']),
          _row(Icons.palette_outlined, "Color", _pendingMetadata!['color']),
          _row(Icons.history_edu_outlined, "Details", _pendingMetadata!['marks']),
        ],
      ),
    );
  }

  Widget _row(IconData icon, String title, String val) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.blueGrey),
          const SizedBox(width: 10),
          Text("$title: ", style: const TextStyle(fontWeight: FontWeight.w600)),
          Expanded(child: Text(val, style: const TextStyle(color: Colors.black87))),
        ],
      ),
    );
  }

  Future<void> _saveListing() async {
    print("Saving to database...");
  }
}