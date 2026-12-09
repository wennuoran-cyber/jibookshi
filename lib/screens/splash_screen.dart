import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/reading_provider.dart';
import '../widgets/chick_widgets.dart';
import 'bookshelf_screen.dart';

/// 1.2초 브랜드 스플래시 — 그 사이 로컬 저장소와 기본 서재를 미리 준비해 두어
/// 책장 진입 시 흰 화면/오류가 없도록 한다.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;
  late final Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
    _scale = CurvedAnimation(parent: _ctrl, curve: Curves.elasticOut);
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeIn);
    _ctrl.forward();
    _boot();
  }

  Future<void> _boot() async {
    final provider = context.read<ReadingProvider>();
    await Future.wait([
      provider.initLoad(),
      Future.delayed(const Duration(milliseconds: 1200)),
    ]);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => const BookshelfScreen(),
        transitionsBuilder: (_, anim, __, child) => FadeTransition(opacity: anim, child: child),
        transitionDuration: const Duration(milliseconds: 350),
      ),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF7F0),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ScaleTransition(scale: _scale, child: const ChickMascot(pose: ChickPose.reading, size: 120)),
            const SizedBox(height: 22),
            FadeTransition(
              opacity: _fade,
              child: const Column(
                children: [
                  Text('鸡 book 失',
                      style: TextStyle(
                          fontSize: 30, fontWeight: FontWeight.bold, color: Color(0xFF3E352E), letterSpacing: 2)),
                  SizedBox(height: 6),
                  Text('MeetBooks',
                      style: TextStyle(fontSize: 14, color: Color(0xFF8C7B6E), letterSpacing: 3)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
