import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/home/home_page.dart';
import '../features/onboarding/onboarding_page.dart';
import 'providers.dart';

/// 强调色沿用晨报 PDF 的 #D2503C，保持跨端识别度
const _seed = Color(0xFFD2503C);

class StudentOverviewApp extends ConsumerWidget {
  const StudentOverviewApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider);

    return MaterialApp(
      title: '学生每日总览',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: _seed,
        brightness: Brightness.light,
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: _seed,
        brightness: Brightness.dark,
      ),
      themeMode: ThemeMode.system,
      home: profile.when(
        loading: () => const _Splash(),
        error: (e, _) => _StartupError(error: e),
        // 没有档案 = 还没引导过
        data: (p) => p == null ? const OnboardingPage() : const HomePage(),
      ),
    );
  }
}

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
}

class _StartupError extends StatelessWidget {
  const _StartupError({required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 40),
              const SizedBox(height: 12),
              const Text('启动失败', style: TextStyle(fontSize: 18)),
              const SizedBox(height: 8),
              // 只给类型，不把堆栈丢给用户
              Text('${error.runtimeType}', textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}
