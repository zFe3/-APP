import 'dart:async';
import 'icons/phosphor_icons.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/guide/quick_start_guide_host.dart';
import '../features/home/home_page.dart';
import '../features/onboarding/onboarding_page.dart';
import 'app_theme.dart';
import 'providers.dart';
import 'route_observer.dart';

class StudentOverviewApp extends ConsumerStatefulWidget {
  const StudentOverviewApp({super.key});

  @override
  ConsumerState<StudentOverviewApp> createState() =>
      _StudentOverviewAppState();
}

class _StudentOverviewAppState extends ConsumerState<StudentOverviewApp>
    with WidgetsBindingObserver {
  bool _firstOpenHandled = false;

  /// 引导宿主需要拿 Navigator 来 push 课表页 / pop 回首页（见 R21 引导）。
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(_settleLaundryOnOpen());
        unawaited(_syncReminderOnOpen(isResume: false));
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // 首次 resumed 由上面的 post-frame 统一处理；之后每次回到前台再检查缓存日期。
    if (state == AppLifecycleState.resumed && _firstOpenHandled) {
      unawaited(_settleLaundryOnOpen());
      unawaited(_syncReminderOnOpen(isResume: true));
    }
  }

  /// 打开 App / 回前台时结算到期晾晒：按天，到期自动回可穿；
  /// 同时刷新推荐/衣柜/脏衣篓入口，避免停在昨天的状态。
  Future<void> _settleLaundryOnOpen() async {
    try {
      await ref.read(laundryProvider.notifier).reload();
    } catch (e, st) {
      debugPrint('[R16] laundry settlement failed: $e\n$st');
    }
  }

  /// 打开 App / 回前台时同步提醒。
  ///
  /// 缓存停在昨天或更早时：冷启动由首页的天气加载触发重拉（加载完成会调
  /// onWeatherLoaded 重排）；回到前台时首页不会自动重拉，所以这里主动
  /// invalidate 天气，让首页与通知一起更新。
  Future<void> _syncReminderOnOpen({required bool isResume}) async {
    if (!isResume) _firstOpenHandled = true;
    try {
      final profile = await ref.read(profileProvider.future);
      if (profile == null || !mounted) return;
      final service = ref.read(dailyReminderServiceProvider);
      final result = await service.onAppOpened();
      if (isResume && result.needsWeatherRefresh && mounted) {
        ref.invalidate(weatherProvider);
      }
    } catch (e, st) {
      debugPrint('[R11] app reminder sync failed: $e\n$st');
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider);

    return MaterialApp(
      title: '学生每日总览',
      debugShowCheckedModeBanner: false,
      navigatorKey: _navigatorKey,
      navigatorObservers: [appRouteObserver],
      // R21：新手引导宿主盖在 Navigator 之上（遮罩 + 分步卡片），
      // 不改启动逻辑 / 主题 / 本地化 / home 路由三态。
      builder: (context, child) => QuickStartGuideHost(
        navigatorKey: _navigatorKey,
        child: child ?? const SizedBox.shrink(),
      ),
      // 中文界面（通知时间选择器、系统返回/对话框按钮等也用中文）。
      locale: const Locale('zh', 'CN'),
      supportedLocales: const [Locale('zh', 'CN')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      // R20：设计 tokens + 亮/暗两套主题（品牌色 #D2503C 作 seed/装饰，
      // 交互主色用同色系可读加深/提亮，见 design_tokens.dart）。
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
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
              const Icon(PhosphorRegular.warningCircle, size: 40),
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
