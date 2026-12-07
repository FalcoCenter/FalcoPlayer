import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

void main() {
  runApp(const FalcoPlayerApp());
}

class FalcoPlayerApp extends StatelessWidget {
  const FalcoPlayerApp({super.key});

  static const gold = Color(0xFFD6AD55);
  static const background = Color(0xFF090909);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'FALCO PLAYER',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: background,
        colorScheme: const ColorScheme.dark(
          primary: gold,
          secondary: gold,
          surface: Color(0xFF171717),
        ),
        useMaterial3: true,
      ),
      home: const LibraryScreen(),
    );
  }
}

class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'FALCO PLAYER',
          style: TextStyle(
            color: FalcoPlayerApp.gold,
            fontWeight: FontWeight.w900,
            letterSpacing: 2.2,
          ),
        ),
        centerTitle: true,
        backgroundColor: FalcoPlayerApp.background,
      ),
      body: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 24),
            const Text(
              'YOUR MUSIC. YOUR CONTROL.',
              style: TextStyle(
                color: FalcoPlayerApp.gold,
                fontSize: 12,
                letterSpacing: 2,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Your library,\nyour way.',
              style: TextStyle(
                fontSize: 34,
                height: 1.15,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 28),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: const Color(0xFF171717),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: FalcoPlayerApp.gold.withValues(alpha: .35)),
              ),
              child: const Column(
                children: [
                  Icon(Icons.library_music_rounded,
                      size: 54, color: FalcoPlayerApp.gold),
                  SizedBox(height: 14),
                  Text('Your music library is waiting',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                  SizedBox(height: 8),
                  Text(
                    'Add music from your device to start listening offline.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white60, height: 1.5),
                  ),
                ],
              ),
            ),
            const Spacer(),
            const Center(
              child: Text(
                'FALCO CENTER',
                style: TextStyle(
                  color: Colors.white38,
                  letterSpacing: 3,
                  fontSize: 10,
                ),
              ),
            ),
            const SizedBox(height: 18),
          ],
        ),
      ),
    );
  }
}
