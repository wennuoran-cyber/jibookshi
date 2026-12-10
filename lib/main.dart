import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/reading_provider.dart';
import 'screens/bookshelf_screen.dart';
import 'widgets/chick_widgets.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    ChangeNotifierProvider(
      create: (_) => ReadingProvider()..initApp(),
      child: const MeetBooksReleaseApp(),
    ),
  );
}

class MeetBooksReleaseApp extends StatelessWidget {
  const MeetBooksReleaseApp({super.key});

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
      home: const _BrandSplashGate(),
    );
  }
}

class _BrandSplashGate extends StatefulWidget {
  const _BrandSplashGate();

  @override
  State<_BrandSplashGate> createState() => _BrandSplashGateState();
}

class _BrandSplashGateState extends State<_BrandSplashGate> {
  bool _minDelayPassed = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 950), () {
      if (mounted) setState(() => _minDelayPassed = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ReadingProvider>();
    if (_minDelayPassed && provider.isInitialized) {
      return const BookshelfScreen();
    }
    return Scaffold(
      backgroundColor: const Color(0xFFFAF7F0),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ChickMascot(pose: ChickPose.reading, size: 78),
            const SizedBox(height: 14),
            const Text(
              '鸡 book 失 · MeetBooks',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF3E352E),
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              provider.s.tr('app_subtitle'),
              style: const TextStyle(fontSize: 12.5, color: Color(0xFF8C7B6E)),
            ),
          ],
        ),
      ),
    );
  }
}
