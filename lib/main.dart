import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:google_generative_ai/google_generative_ai.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.blueAccent,
      ),
      home: const EnglishTutorScreen(),
    );
  }
}

class EnglishTutorScreen extends StatefulWidget {
  const EnglishTutorScreen({super.key});

  @override
  State<EnglishTutorScreen> createState() => _EnglishTutorScreenState();
}

class _EnglishTutorScreenState extends State<EnglishTutorScreen> {
  // 1. අවශ්‍ය Variables
  late stt.SpeechToText _speech;
  late FlutterTts _flutterTts;
  bool _isListening = false;
  String _userText = "Press the mic and start speaking...";
  String _aiResponse = "";
  bool _isLoading = false;

  // 2. Gemini API Setup (මෙහි ඔබේ API KEY එක දමන්න)
  final String _apiKey = 'AIzaSyBf5m6Adv5eYJvLDH3_ghgTZc2mATSXf5M'; 
  late final GenerativeModel _model;

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();
    _flutterTts = FlutterTts();
    
    // Gemini Model එක සකසා ගැනීම
    _model = GenerativeModel(
      model: 'gemini-3-flash-preview',
      apiKey: _apiKey,
    );

    _initTTS();
  }

  // TTS (කතා කිරීමේ) සැකසුම්
  void _initTTS() async {
    await _flutterTts.setLanguage("en-US");
    await _flutterTts.setPitch(1.0);
    await _flutterTts.setSpeechRate(0.5); // වේගය පාලනය කිරීමට
  }

  // 3. සවන් දීම පටන් ගන්න (Listen)
  void _listen() async {
    if (!_isListening) {
      bool available = await _speech.initialize(
        onStatus: (val) => print('onStatus: $val'),
        onError: (val) => print('onError: $val'),
      );

      if (available) {
        setState(() => _isListening = true);
        _speech.listen(
          onResult: (val) {
            setState(() {
              _userText = val.recognizedWords;
            });
            // කතා කර අවසන් වූ විට ස්වයංක්‍රීයව AI වෙත යැවීම (Optional logic)
          },
          localeId: "en_US", // ඉංග්‍රීසි භාෂාවට සවන් දීමට
        );
      }
    } else {
      setState(() => _isListening = false);
      _speech.stop();
      // කතා කිරීම නැවැත්වූ විට Gemini වෙත යවමු
      if (_userText.isNotEmpty && _userText != "Press the mic and start speaking...") {
        _sendToGemini(_userText);
      }
    }
  }

  // 4. Gemini වෙත යවා පිළිතුර ලබා ගැනීම
  Future<void> _sendToGemini(String text) async {
    setState(() => _isLoading = true);

    // AI එකට උපදෙස් (System Prompt logic inside user prompt)
    final prompt = '''
    Act as a friendly English tutor. 
    The user said: "$text". 
    1. If there is a grammar mistake, correct it gently.
    2. Then, reply to the conversation naturally to keep it going.
    Keep the response short and conversational.
    ''';

    try {
      final content = [Content.text(prompt)];
      final response = await _model.generateContent(content);

      setState(() {
        _aiResponse = response.text ?? "Sorry, I didn't get that.";
        _isLoading = false;
      });

      // පිළිතුර පැමිණි පසු එය කියවන්න
      _speak(_aiResponse);

    } catch (e) {
      setState(() {
        _aiResponse = "Error: $e";
        _isLoading = false;
      });
    }
  }

  // 5. AI පිළිතුර හඬින් කියවීම (Speak)
  Future<void> _speak(String text) async {
    await _flutterTts.speak(text);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("AI English Tutor")),
      body: Padding(
        padding: const EdgeInsets.all(20.0), // මෙන්න මෙහෙම වරහන් දාන්න
        child: Column(
          children: [
            // Userගේ කතාව
            Expanded(
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("You said:", style: TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 5),
                      Text(_userText, style: const TextStyle(fontSize: 18)),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            
            // AI පිළිතුර
            Expanded(
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.green.shade200),
                ),
                child: _isLoading 
                  ? const Center(child: CircularProgressIndicator())
                  : SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text("Tutor says:", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
                          const SizedBox(height: 5),
                          Text(_aiResponse, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w500)),
                        ],
                      ),
                    ),
              ),
            ),
            const SizedBox(height: 30),
            
            // Mic Button
            GestureDetector(
              onTap: _listen,
              child: CircleAvatar(
                radius: 35,
                backgroundColor: _isListening ? Colors.red : Colors.blueAccent,
                child: Icon(
                  _isListening ? Icons.stop : Icons.mic,
                  color: Colors.white,
                  size: 35,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(_isListening ? "Listening..." : "Tap to Speak"),
          ],
        ),
      ),
    );
  }
}