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
      title: '물실호BOOK · MeetBooks',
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
    // 전환(스플래시) 페이지: 한글 브랜드명 + 영문명 + 부제 (언어 설정과 무관하게 고정)
    final noAnim = MediaQuery.disableAnimationsOf(context);
    return Scaffold(
      backgroundColor: const Color(0xFFFAF7F0),
      body: Center(
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0, end: 1),
          duration: noAnim ? Duration.zero : const Duration(milliseconds: 500),
          builder: (context, value, child) => Opacity(opacity: value, child: child),
          child: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ChickMascot(pose: ChickPose.reading, size: 78),
              SizedBox(height: 16),
              Text(
                '물실호BOOK',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF3E352E),
                  letterSpacing: 0.5,
                ),
              ),
              SizedBox(height: 4),
              Text(
                'MeetBooks',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFFD88C6A),
                  letterSpacing: 2,
                ),
              ),
              SizedBox(height: 14),
              Text(
                '좋은 기회를 놓치지 마세요',
                style: TextStyle(fontSize: 13, color: Color(0xFF8C7B6E)),
              ),
            ],
          ),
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
