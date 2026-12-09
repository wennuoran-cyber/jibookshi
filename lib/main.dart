import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/reading_provider.dart';
import 'screens/splash_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    ChangeNotifierProvider(
      create: (_) => ReadingProvider(),
      child: const MeetBooksApp(),
    ),
  );
}

class MeetBooksApp extends StatelessWidget {
  const MeetBooksApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '鸡 book 失 · MeetBooks',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFFAF7F0),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFD88C6A),
          surface: const Color(0xFFFAF7F0),
        ),
      ),
      home: const SplashScreen(),
    );
  }
}
