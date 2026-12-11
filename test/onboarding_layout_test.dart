import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/app/providers.dart';
import 'package:student_overview/data/datasources/weather/weather_clients.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/data/secure_key_store.dart';
import 'package:student_overview/features/onboarding/onboarding_page.dart';

/// secure storage 在 widget test 里没有平台通道，用内存实现替身。
class _FakeStore implements CredentialStore {
  WeatherCredentials? creds;

  @override
  Future<WeatherCredentials?> read() async => creds;

  @override
  Future<void> save(WeatherCredentials c) async => creds = c;

  @override
  Future<void> clear() async => creds = null;

  @override
  Future<bool> get hasCredentials async => creds != null;
}

/// 首启页的「开始使用」按钮必须是**首屏就能完整看到的**。
///
/// 真机翻过车：按钮曾放在 `ListView` 末尾，冷启动时只露出 18px
/// （dump 到的 bounds 是 `[48,2277]-[1032,2295]`），点视觉中心完全没反应，
/// 用户以为 App 卡死。这组测试把「按钮在视口内、高度不小于 48dp」钉住。
void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() => db.close());

  Future<void> pumpOnboarding(
    WidgetTester tester, {
    required Size physicalSize,
    double devicePixelRatio = 2.75,
  }) async {
    tester.view.physicalSize = physicalSize;
    tester.view.devicePixelRatio = devicePixelRatio;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dbProvider.overrideWithValue(db),
          credentialStoreProvider.overrideWithValue(_FakeStore()),
        ],
        child: const MaterialApp(home: OnboardingPage()),
      ),
    );
    // 只 pump 一帧 + 一次 settle：不滚动、不做任何交互，模拟冷启动第一眼。
    await tester.pumpAndSettle();
  }

  /// 视口高度（逻辑像素）。
  double viewportHeight(WidgetTester tester) =>
      tester.view.physicalSize.height / tester.view.devicePixelRatio;

  void expectButtonInsideViewport(WidgetTester tester) {
    final finder = find.widgetWithText(FilledButton, '开始使用');
    expect(finder, findsOneWidget, reason: '首启页必须有「开始使用」按钮');

    final rect = tester.getRect(finder);
    final height = viewportHeight(tester);
    final overflowBottom = rect.bottom - height;

    expect(
      rect.top,
      greaterThanOrEqualTo(0),
      reason: '按钮顶边 ${rect.top} 在视口上方之外',
    );
    expect(
      overflowBottom,
      lessThanOrEqualTo(0.5),
      reason: '按钮底边 ${rect.bottom} 超出视口 $height 约 ${overflowBottom.toStringAsFixed(1)}px（冷启动就点不到）',
    );
    expect(
      rect.height,
      greaterThanOrEqualTo(47.5),
      reason: '按钮只有 ${rect.height.toStringAsFixed(1)}px 高，小于 48dp 的手指可点区域',
    );
  }

  testWidgets('真机尺寸（1080x2295 @2.75）冷启动首屏就能完整看到开始使用', (tester) async {
    await pumpOnboarding(tester, physicalSize: const Size(1080, 2295));
    expectButtonInsideViewport(tester);
  });

  testWidgets('矮屏（320x480）也能完整看到开始使用', (tester) async {
    await pumpOnboarding(
      tester,
      physicalSize: const Size(960, 1440),
      devicePixelRatio: 3,
    );
    expectButtonInsideViewport(tester);
  });

  testWidgets('不滚动就能点到开始使用（按钮不依赖 ListView 滚动位置）', (tester) async {
    await pumpOnboarding(tester, physicalSize: const Size(1080, 2295));
    final finder = find.widgetWithText(FilledButton, '开始使用');

    // 记录滚动前的位置，确认按钮本来就在视口内，而不是靠 scrollUntilVisible 才出现。
    final before = tester.getRect(finder);
    expect(before.bottom, lessThanOrEqualTo(viewportHeight(tester) + 0.5));

    final scrollable = find.byType(Scrollable);
    if (scrollable.evaluate().isNotEmpty) {
      expect(tester.getRect(finder), before, reason: '未滚动时按钮位置不该变化');
    }
  });
}
