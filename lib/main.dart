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
        pageTransitionsTheme: PageTransitionsTheme(
          builders: {for (final t in TargetPlatform.values) t: const _MotionAwareTransitions()},
        ),
        scaffoldBackgroundColor: const Color(0xFFFAF7F0),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFD88C6A),
          surface: const Color(0xFFFAF7F0),
        ),
      ),
      builder: (context, child) {
        final p = context.watch<ReadingProvider>();
        final mq = MediaQuery.of(context);
        return MediaQuery(
          data: mq.copyWith(
            textScaler: p.textScale == 1.0 ? mq.textScaler : TextScaler.linear(p.textScale),
            disableAnimations: mq.disableAnimations || p.reduceMotion,
          ),
          child: child!,
        );
      },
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

class _MotionAwareTransitions extends PageTransitionsBuilder {
  const _MotionAwareTransitions();

  @override
  Widget buildTransitions<T>(PageRoute<T> route, BuildContext context,
      Animation<double> animation, Animation<double> secondary, Widget child) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return FadeTransition(opacity: animation, child: child);
  }
}
