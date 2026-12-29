import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Feedback;
import 'package:student_overview/app/app_theme.dart';
import 'package:student_overview/app/icons/unipage_icons.dart';
import 'package:student_overview/app/providers.dart';
import 'package:student_overview/app/shell_tab.dart';
import 'package:student_overview/app/widgets/app_widgets.dart';
import 'package:student_overview/core/constants/enums.dart';
import 'package:student_overview/core/constants/guide_versions.dart';
import 'package:student_overview/data/datasources/weather/hourly_point.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/data/repositories/outfit_repository.dart';
import 'package:student_overview/data/repositories/schedule_repository.dart';
import 'package:student_overview/data/repositories/todo_repository.dart';
import 'package:student_overview/data/repositories/wardrobe_repository.dart';
import 'package:student_overview/data/repositories/weather_repository.dart';
import 'package:student_overview/domain/demo_wardrobe.dart';
import 'package:student_overview/domain/fitting.dart';
import 'package:student_overview/domain/outfit_view.dart';
import 'package:student_overview/domain/timetable/course_parser.dart';
import 'package:student_overview/domain/timetable/timetable_entry.dart';
import 'package:student_overview/domain/todo.dart';
import 'package:student_overview/domain/weather_digest.dart';
import 'package:student_overview/domain/weather_merger.dart';
import 'package:student_overview/features/guide/guide_anchors.dart';
import 'package:student_overview/features/home/home_page.dart';
import 'package:student_overview/features/home/widgets/outfit_mannequin.dart';
import 'package:student_overview/features/home/widgets/weather_card.dart';
import 'package:student_overview/features/todo/todo_editor_sheet.dart';
import 'package:student_overview/features/todo/todo_page.dart';

/// R28 阶段二 2B · 今天页（Mochi B）验收测试。
///
/// 覆盖：
/// - 顶栏只留 `?`（左上）+ 城市/今天 + 刷新天气（亮/暗）；无铃铛/衣橱/待办/设置/专注卡；
/// - 大标题副标题（真实日期/周次/城市）、天气 hero 映射（kicker=weather-now、降水/单源）、
///   PE 行 3 枚 ChoiceChip、紧凑穿搭卡（无模型/锁定/换一套/脏衣篓/调整衣柜）；
/// - 反馈：有点冷写校准并显示结果；正好零写入；重置取消/确认/`已重置校准`；
/// - 锁定态：已锁定 + 反馈禁用且不写入 + 进入试衣间仍可点；
/// - 今日安排：28dp 图标块行、逾期标签（明天 B2）、今天/明天切换、快速添加、勾选、编辑；
/// - 360×800 / 320×480 无 overflow；暗色无异常；
/// - WeatherCard 五态（fresh / cached / 单源 / 空态）Mochi 映射。
void main() {
  late AppDatabase db;
  late DateTime now;
  late int cityId;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    now = DateTime(2026, 12, 28, 20); // 周一；开学 2026-09-07 → 第 17 周
    final wardrobe = WardrobeRepository(db, clock: () => now);
    for (final item in demoWardrobe) {
      await wardrobe.addClothing(item);
    }
    for (final shoe in demoShoes) {
      await wardrobe.addShoe(shoe);
    }
    cityId = await db
        .into(db.cities)
        .insert(
          CitiesCompanion.insert(
            name: '大连',
            latitude: 38.9,
            longitude: 121.6,
            createdAt: now,
          ),
        );
    await db
        .into(db.userProfiles)
        .insert(
          UserProfilesCompanion.insert(
            id: const Value(1),
            defaultCityId: Value(cityId),
            guideVersion: const Value(kCurrentGuideVersion),
            createdAt: now,
            updatedAt: now,
          ),
        );
    await ScheduleRepository(db).replaceAllDetailed(
      slots: [
        TimetableSlotDraft(
          course: ParsedCourse(
            weekday: 1,
            startMin: 8 * 60,
            endMin: 8 * 60 + 45,
            title: '高等数学 A1',
            location: '综合楼 201',
          ),
          weeksMask: 0,
          fromPeriod: 1,
          toPeriod: 2,
        ),
        TimetableSlotDraft(
          course: ParsedCourse(
            weekday: 1,
            startMin: 10 * 60,
            endMin: 10 * 60 + 45,
            title: '大学英语',
            location: '文科楼 305',
          ),
          weeksMask: 0,
          fromPeriod: 3,
          toPeriod: 3,
        ),
        TimetableSlotDraft(
          course: ParsedCourse(
            weekday: 2,
            startMin: 9 * 60,
            endMin: 9 * 60 + 45,
            title: '大学物理',
            location: '理科楼 101',
          ),
          weeksMask: 0,
          fromPeriod: 1,
          toPeriod: 2,
        ),
      ],
      semesterStart: '2026-09-07',
      maxWeek: 19,
    );
  });

  tearDown(() => db.close());

  WeatherLoadResult fakeWeather({
    WeatherSourceMode mode = WeatherSourceMode.singleOpenMeteo,
    double feelsUsed = -10,
    bool dual = false,
  }) {
    final hours = [
      HourlyPoint(
        localTime: DateTime(2026, 12, 28, 8),
        tempC: -6,
        feelsC: -10,
        humidityPct: 45,
        windScale: 2,
        windSpeedMs: 4,
        precipProbPct: 10,
        weatherCode: 0,
        condition: '晴',
      ),
      HourlyPoint(
        localTime: DateTime(2026, 12, 28, 12),
        tempC: -4,
        feelsC: -8,
        humidityPct: 45,
        windScale: 3,
        windSpeedMs: 5,
        precipProbPct: 20,
        weatherCode: 3,
        condition: '阴',
      ),
      HourlyPoint(
        localTime: DateTime(2026, 12, 28, 18),
        tempC: -5,
        feelsC: -9,
        humidityPct: 45,
        windScale: 3,
        windSpeedMs: 5,
        precipProbPct: 20,
        weatherCode: 61,
        condition: '雨',
      ),
    ];
    return WeatherLoadResult(
      status: WeatherLoadStatus.fresh,
      weather: MergedWeather(
        hours: hours,
        feelsUsed: feelsUsed,
        feelsRef: feelsUsed,
        feelsQw: feelsUsed,
        sourceDelta: 0,
        tempDelta: 0,
        confidence: Confidence.high,
        mode: mode,
        notes: const [],
      ),
      age: Duration.zero,
    );
  }

  /// 暖天（体感 20℃）夹具：厚羽绒服在这套天气下属「越规则」（20℃ 以上不用穿羽绒）。
  ///
  /// 时间/城市与 `now`（12 月 28 日 20:00）对齐，保证当前天气行与评估同日同源。
  WeatherLoadResult warmWeather() {
    final hours = [
      for (final h in [8, 12, 18])
        HourlyPoint(
          localTime: DateTime(2026, 12, 28, h),
          tempC: 22,
          feelsC: 20,
          humidityPct: 45,
          windScale: 3,
          windSpeedMs: 5,
          precipProbPct: 20,
          weatherCode: 0,
          condition: '晴',
        ),
    ];
    return WeatherLoadResult(
      status: WeatherLoadStatus.fresh,
      weather: MergedWeather(
        hours: hours,
        feelsUsed: 20,
        feelsRef: 20,
        feelsQw: 20,
        sourceDelta: 0,
        tempDelta: 0,
        confidence: Confidence.high,
        mode: WeatherSourceMode.singleOpenMeteo,
        notes: const [],
      ),
      age: Duration.zero,
    );
  }

  overrides({WeatherLoadResult? weather}) => [
    dbProvider.overrideWithValue(db),
    laundryClockProvider.overrideWithValue(() => now),
    todoClockProvider.overrideWithValue(() => now),
    weatherProvider.overrideWith((ref) async => weather ?? fakeWeather()),
  ];

  Future<void> pumpHome(
    WidgetTester tester, {
    Size size = const Size(390, 844),
    ThemeData? theme,
    bool withShell = false,
    ValueChanged<ShellTab>? onSelect,
    WeatherLoadResult? weather,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final Widget page = withShell
        ? ShellScope(
            currentTab: ShellTab.today,
            onSelect: onSelect ?? (_) {},
            child: const HomePage(),
          )
        : const HomePage();
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: overrides(weather: weather),
        child: MaterialApp(theme: theme ?? AppTheme.light(), home: page),
      ),
    );
    await tester.pumpAndSettle();
  }

  ProviderContainer containerOf(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(HomePage)));

  Future<void> scrollTo(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
  }

  /// 造一条今天的锁定快照（参考 `home_outfit_lock_test.dart` fixture）。
  Future<void> seedLock() async {
    final container = ProviderContainer(overrides: overrides());
    try {
      final deck = await container.read(outfitDeckProvider.future);
      expect(deck, isNotEmpty);
      await OutfitRepository(db)
          .saveLock(day: now, view: OutfitView.fromRecommendation(deck.first));
    } finally {
      container.dispose();
    }
  }

  // ---------------------------------------------------------------------------
  // 1. 顶栏 / 大标题 / 页面骨架（亮 + 暗）
  // ---------------------------------------------------------------------------

  for (final (themeName, theme) in <(String, ThemeData)>[
    ('亮色', AppTheme.light()),
    ('暗色', AppTheme.dark()),
  ]) {
    testWidgets('顶栏只留 ? + 城市 + 刷新；无铃铛/衣橱/待办/设置/专注卡；关键区块齐全（$themeName）', (
      tester,
    ) async {
      await pumpHome(tester, theme: theme);
      expect(tester.takeException(), isNull);

      final appBar = find.byType(AppBar);
      expect(appBar, findsOneWidget);
      expect(
        find.descendant(of: appBar, matching: find.text('大连')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: appBar,
          matching: find.byKey(const ValueKey('app-help-button')),
        ),
        findsOneWidget,
        reason: '? 仍在左上',
      );
      expect(
        find.descendant(
          of: appBar,
          matching: find.byKey(const Key('home-refresh-weather')),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: appBar, matching: find.byTooltip('刷新天气')),
        findsOneWidget,
      );
      // 顶栏只有 `?`（不是 IconButton）与刷新圆按钮；无其它 IconButton。
      expect(
        find.descendant(of: appBar, matching: find.byType(IconButton)),
        findsNothing,
      );
      expect(find.byKey(const Key('home-todo-button')), findsNothing);
      expect(find.byTooltip('待办'), findsNothing);
      expect(find.byTooltip('衣柜'), findsNothing);
      expect(find.byTooltip('设置'), findsNothing);
      expect(find.byTooltip('提醒'), findsNothing);
      expect(find.byIcon(UnipageIcons.bell), findsNothing);

      // 大标题 + 副标题：真实日期/星期/周次/城市。
      expect(
        tester.widget<Text>(find.byKey(const Key('home-title'))).data,
        '今天',
      );
      expect(
        tester.widget<Text>(find.byKey(const Key('home-subtitle'))).data,
        '12月28日 周一 · 第 17 周 · 大连',
      );

      // 天气 hero：kicker 保留 weather-now；大数字/现象/体感/降水/单源。
      final weatherAnchor = find.byKey(
        GuideAnchors.keyOf(GuideAnchorIds.homeWeather),
      );
      expect(weatherAnchor, findsOneWidget);
      expect(
        find.descendant(
          of: weatherAnchor,
          matching: find.byKey(const Key('weather-now')),
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('weather-now')), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('weather-now'))).data,
        '大连 · 天气 · 雨 · 3 级风',
      );
      expect(find.text('-5°'), findsOneWidget);
      expect(find.text('体感 -10° · 早 -10 / 午 -8 / 晚 -9'), findsOneWidget);
      expect(find.text('降水 20%'), findsOneWidget);
      expect(find.text('单源'), findsOneWidget);
      expect(find.textContaining('缓存'), findsNothing);
      expect(find.text('刷新'), findsNothing);

      // PE 行：3 枚 ChoiceChip + 绿色 activity 块（无条件渲染）。
      expect(find.byType(ChoiceChip), findsNWidgets(3));
      expect(find.text('今天没体育课'), findsOneWidget);
      expect(find.text('体育课 · 室内'), findsOneWidget);
      expect(find.text('体育课 · 室外'), findsOneWidget);
      expect(find.byIcon(UnipageIcons.activity), findsOneWidget);

      // 今天穿什么：紧凑卡；无人体模型/锁定按钮/换一套/脏衣篓/调整衣柜。
      final outfitAnchor = find.byKey(
        GuideAnchors.keyOf(GuideAnchorIds.homeOutfit),
      );
      expect(outfitAnchor, findsOneWidget);
      expect(
        find.descendant(
          of: outfitAnchor,
          matching: find.byKey(const Key('home-enter-fitting')),
        ),
        findsOneWidget,
      );
      expect(find.text('今天穿什么'), findsOneWidget);
      expect(find.byType(OutfitMannequin), findsNothing);
      expect(find.byKey(const Key('outfit-lock-button')), findsNothing);
      expect(find.byKey(const Key('outfit-shuffle-button')), findsNothing);
      expect(find.byKey(const Key('outfit-fitting-button')), findsNothing);
      expect(find.byKey(const Key('laundry-basket-button')), findsNothing);
      expect(find.byKey(const Key('outfit-adjust-button')), findsNothing);

      // 标题用真实件名（外 → 内，最多 3 件），不写死示例数据。
      final deck = await containerOf(tester).read(outfitDeckProvider.future);
      final view = OutfitView.fromRecommendation(deck.first);
      final expectedTitle = [
        ...view.partsInSlot(OutfitPartSlot.upperShell),
        ...view.partsInSlot(OutfitPartSlot.upperOuter),
        ...view.partsInSlot(OutfitPartSlot.upperMid),
        ...view.partsInSlot(OutfitPartSlot.upperInner),
      ].take(3).map((p) => p.name).join(' + ');
      expect(expectedTitle, isNotEmpty);
      expect(find.text(expectedTitle), findsOneWidget);
      expect(find.textContaining('羊毛衫'), findsNothing);

      // 冷热徽标 + 当前天气行 + 反馈三键 + 重置 + 进入试衣间。
      expect(find.byKey(const Key('outfit-fit-badge')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('outfit-fit-badge')),
          matching: find.text(deck.first.fitLabel),
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('outfit-manual-badge')), findsNothing);
      expect(find.byKey(const Key('outfit-weather-now')), findsOneWidget);
      expect(find.text('雨 · 当前 -5℃ · 体感 -9℃'), findsOneWidget);
      expect(
        find.byKey(const Key('outfit-feedback-slightlyCold')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('outfit-feedback-justRight')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('outfit-feedback-slightlyHot')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('outfit-feedback-reset')), findsOneWidget);
      expect(find.byKey(const Key('home-enter-fitting')), findsOneWidget);

      // 今日安排：头部 + 卡 + 快速添加 + 查看全部；无专注卡。
      final todoAnchor = find.byKey(
        GuideAnchors.keyOf(GuideAnchorIds.homeTodo),
      );
      expect(todoAnchor, findsOneWidget);
      expect(
        find.descendant(
          of: todoAnchor,
          matching: find.byKey(const Key('home-todo-card')),
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(GuideAnchors.keyOf(GuideAnchorIds.homeFocus)),
        findsNothing,
        reason: '今天页不再有专注卡锚点',
      );
      expect(find.byKey(const Key('home-agenda-tab-today')), findsOneWidget);
      expect(find.byKey(const Key('home-agenda-tab-tomorrow')), findsOneWidget);
      expect(find.byKey(const Key('home-todo-view-all')), findsOneWidget);
      expect(
        find.byKey(const Key('home-todo-quick-add-field')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('home-todo-quick-add-button')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('home-focus-card')), findsNothing);
      expect(find.text('开始专注'), findsNothing);
      expect(find.text('专注'), findsNothing);

      // 免责声明仍在列表末尾。
      await tester.scrollUntilVisible(
        find.textContaining('参数尚未用真实反馈标定'),
        240,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('参数尚未用真实反馈标定'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  // ---------------------------------------------------------------------------
  // 2. 进入试衣间：壳层内切 Tab
  // ---------------------------------------------------------------------------

  testWidgets('进入试衣间：壳层内切到试衣间 Tab（不 push 新页）', (tester) async {
    ShellTab? selected;
    await pumpHome(tester, withShell: true, onSelect: (tab) => selected = tab);
    await scrollTo(tester, find.byKey(const Key('home-enter-fitting')));
    await tester.tap(find.byKey(const Key('home-enter-fitting')));
    await tester.pumpAndSettle();
    expect(selected, ShellTab.fitting);
    expect(find.byType(HomePage), findsOneWidget);
  });

  // ---------------------------------------------------------------------------
  // 3. R26 反馈：有点冷 / 正好零写入 / 重置
  // ---------------------------------------------------------------------------

  testWidgets('反馈「有点冷」：写校准 + 结果提示含本次/累计；选中态停在有点冷', (tester) async {
    await pumpHome(tester);
    expect(await db.select(db.calibrationBins).get(), isEmpty);

    await scrollTo(
      tester,
      find.byKey(const Key('outfit-feedback-slightlyCold')),
    );
    await tester.tap(find.byKey(const Key('outfit-feedback-slightlyCold')));
    await tester.pumpAndSettle();

    final result = tester
        .widget<Text>(find.byKey(const Key('outfit-feedback-result')))
        .data!;
    expect(result, contains('已记下：有点冷'));
    expect(result, contains('需求偏置 +0.03 clo'));
    expect(result, contains('已按新偏置重算'));

    final bins = await db.select(db.calibrationBins).get();
    expect(bins, hasLength(1));
    expect(bins.single.rBias, closeTo(0.03, 1e-9));
    final vote = containerOf(tester).read(outfitFeedbackProvider);
    expect(vote, isNotNull);
    expect(vote!.feedback, Feedback.slightlyCold);
    expect(vote.manual, isFalse);

    final segmented = tester.widget<MochiSegmented>(
      find.ancestor(
        of: find.byKey(const Key('outfit-feedback-slightlyCold')),
        matching: find.byType(MochiSegmented),
      ),
    );
    expect(segmented.selectedIndex, 0);
  });

  testWidgets('反馈「正好」：零写入——outfits 行/明细/校准不变、无提示、不重算', (tester) async {
    await pumpHome(tester);
    final outfitBefore = await db.select(db.outfits).getSingle();
    final itemsBefore = await db.select(db.outfitItems).get();
    expect(itemsBefore, isNotEmpty);
    expect(await db.select(db.calibrationBins).get(), isEmpty);

    await scrollTo(tester, find.byKey(const Key('outfit-feedback-justRight')));
    await tester.tap(find.byKey(const Key('outfit-feedback-justRight')));
    await tester.pumpAndSettle();

    final outfitAfter = await db.select(db.outfits).getSingle();
    expect(outfitAfter.id, outfitBefore.id);
    expect(outfitAfter.rNeed, outfitBefore.rNeed);
    expect(outfitAfter.rWear, outfitBefore.rWear);
    expect(outfitAfter.feedback, isNull);
    expect(outfitAfter.feedbackAt, isNull);
    expect(outfitAfter.isManual, isFalse);
    expect(
      (await db.select(db.outfitItems).get()).map((e) => e.nameSnapshot),
      itemsBefore.map((e) => e.nameSnapshot),
    );
    expect(await db.select(db.calibrationBins).get(), isEmpty);
    expect(find.byKey(const Key('outfit-feedback-result')), findsNothing);
    expect(containerOf(tester).read(outfitFeedbackProvider), isNull);

    final segmented = tester.widget<MochiSegmented>(
      find.ancestor(
        of: find.byKey(const Key('outfit-feedback-justRight')),
        matching: find.byType(MochiSegmented),
      ),
    );
    expect(segmented.selectedIndex, 1, reason: '默认停在正好');
  });

  testWidgets('重置校准：取消无副作用；确认清空校准/清提示并提示「已重置校准」', (tester) async {
    await pumpHome(tester);
    await scrollTo(
      tester,
      find.byKey(const Key('outfit-feedback-slightlyCold')),
    );
    await tester.tap(find.byKey(const Key('outfit-feedback-slightlyCold')));
    await tester.pumpAndSettle();
    expect(await db.select(db.calibrationBins).get(), hasLength(1));
    final resultBefore = tester
        .widget<Text>(find.byKey(const Key('outfit-feedback-result')))
        .data!;

    await scrollTo(tester, find.byKey(const Key('outfit-feedback-reset')));
    await tester.tap(find.byKey(const Key('outfit-feedback-reset')));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('重置校准？'), findsOneWidget);
    expect(
      find.byKey(const Key('outfit-feedback-reset-cancel')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('outfit-feedback-reset-confirm')),
      findsOneWidget,
    );

    // 取消：校准与提示都不动。
    await tester.tap(find.byKey(const Key('outfit-feedback-reset-cancel')));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(await db.select(db.calibrationBins).get(), hasLength(1));
    expect(
      tester.widget<Text>(find.byKey(const Key('outfit-feedback-result'))).data,
      resultBefore,
    );
    expect(find.text('已重置校准'), findsNothing);

    // 确认：清库、清提示、SnackBar。
    await tester.tap(find.byKey(const Key('outfit-feedback-reset')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('outfit-feedback-reset-confirm')));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(await db.select(db.calibrationBins).get(), isEmpty);
    expect(find.byKey(const Key('outfit-feedback-result')), findsNothing);
    expect(containerOf(tester).read(outfitFeedbackProvider), isNull);
    expect(find.text('已重置校准'), findsOneWidget);
    // 等 SnackBar 自动收起，避免测试结束时留计时器。
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  // ---------------------------------------------------------------------------
  // 4. 锁定态：已锁定 + 反馈禁用不写入 + 进入试衣间仍可点
  // ---------------------------------------------------------------------------

  testWidgets('锁定态：已锁定/提示齐全、反馈禁用且不写入；进入试衣间仍可点', (tester) async {
    await seedLock();
    ShellTab? selected;
    await pumpHome(tester, withShell: true, onSelect: (tab) => selected = tab);

    await scrollTo(tester, find.byKey(const Key('outfit-lock-status')));
    expect(
      tester.widget<Text>(find.byKey(const Key('outfit-lock-status'))).data,
      '已锁定',
    );
    expect(find.byKey(const Key('outfit-locked-hint')), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const Key('outfit-locked-hint'))).data,
      contains('去试衣间可解锁'),
      reason: '§5-7：锁定提示须明确「去试衣间解锁」，不能只写已锁定',
    );
    expect(
      find.byKey(const Key('outfit-feedback-locked-hint')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('outfit-lock-button')), findsNothing);
    expect(
      find.byKey(const Key('outfit-feedback-reset')),
      findsOneWidget,
      reason: '重置校准始终可见（锁定也可清校准）',
    );

    // 反馈分段禁用：onTap 为空；点它不写校准、不产生结果。
    final cold = find.byKey(const Key('outfit-feedback-slightlyCold'));
    expect(tester.widget<InkWell>(cold).onTap, isNull);
    final binsBefore = await db.select(db.calibrationBins).get();
    final outfitBefore = await db.select(db.outfits).getSingle();
    await tester.tap(cold, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(
      await db.select(db.calibrationBins).get(),
      hasLength(binsBefore.length),
    );
    expect((await db.select(db.outfits).getSingle()).id, outfitBefore.id);
    expect(find.byKey(const Key('outfit-feedback-result')), findsNothing);
    expect(containerOf(tester).read(outfitFeedbackProvider), isNull);

    // 锁定态仍能进试衣间（去概览可解锁）。
    await scrollTo(tester, find.byKey(const Key('home-enter-fitting')));
    expect(
      tester.widget<InkWell>(find.byKey(const Key('home-enter-fitting'))).onTap,
      isNotNull,
    );
    await tester.tap(find.byKey(const Key('home-enter-fitting')));
    await tester.pumpAndSettle();
    expect(selected, ShellTab.fitting);
  });

  // ---------------------------------------------------------------------------
  // 4b. 语义③：暖天越规则手动套 → 今天卡结论 + 手动徽标 + 提示 + 保暖值
  // ---------------------------------------------------------------------------

  testWidgets('暖天厚羽绒手动套：今天卡=「可能偏热」+「手动」徽标 + 提示 + 保暖值；重启仍在', (
    tester,
  ) async {
    final warm = warmWeather();

    /// 造一套暖天越规则手动套：20℃ 推荐首套（薄长袖 + 薄裤子）上叠穿厚羽绒服
    /// （走真实 `planFittingDrop` 自动落位 = 上层外层；真实拖穿路径由
    /// fitting_room_test / home_fitting_entry_test 覆盖）。保存后重算一次，
    /// 让落库的 rNeed/rWear 与真实拖穿写库一致。
    Future<OutfitView> seedWarmManual() async {
      final tmp = ProviderContainer(overrides: overrides(weather: warm));
      try {
        final deck = await tmp.read(outfitDeckProvider.future);
        expect(deck, isNotEmpty);
        final rows = await tmp.read(wardrobeRowsProvider.future);
        final shoeRows = await tmp.read(shoeRowsProvider.future);
        final base = OutfitView.fromRecommendation(deck.first);
        final clothes = rows.map(clothingToDomain).toList();
        final shoes = shoeRows.map(shoeToDomain).toList();
        expect(
          base.parts.map((p) => p.name),
          containsAll(<String>['薄长袖', '薄裤子']),
          reason: '20℃ 推荐首套不含外套（越规则夹具前提）',
        );
        expect(base.parts.map((p) => p.name), isNot(contains('厚羽绒服')));
        final down = clothes.firstWhere((c) => c.name == '厚羽绒服');
        final edit = planFittingDrop(
          current: base,
          item: FittingItem.clothing(down),
          context: FittingContext(wardrobe: clothes, shoes: shoes),
        );
        expect(edit, isNotNull);
        expect(edit!.added?.name, '厚羽绒服');
        expect(edit.slot, OutfitPartSlot.upperOuter);
        final repo = OutfitRepository(db);
        await repo.saveManualOutfit(
          view: buildFittingManualView(source: base, parts: edit.parts),
          day: now,
          cityName: '大连',
        );
        final evaluated = await repo.manualView(
          now,
          digest: WeatherDigest.from(warm.weather!),
        );
        expect(evaluated, isNotNull);
        await repo.saveManualOutfit(
          view: evaluated!,
          day: now,
          cityName: '大连',
        );
        return evaluated;
      } finally {
        tmp.dispose();
      }
    }

    final manual = await seedWarmManual();
    expect(manual.isManual, isTrue);
    expect(manual.parts.map((p) => p.name), contains('厚羽绒服'));
    expect(manual.fitLabel, '可能偏热', reason: '越规则（20℃ 穿厚羽绒）→ 上身偏厚');
    expect(manual.rNeed, closeTo(0.10625, 1e-9));
    expect(manual.rWear, closeTo(0.488908828125, 1e-9));
    expect(manual.rWear! - manual.rNeed!, greaterThan(0.3));

    await pumpHome(tester, weather: warm);
    await scrollTo(tester, find.byKey(const Key('outfit-fit-badge')));
    expect(
      find.descendant(
        of: find.byKey(const Key('outfit-fit-badge')),
        matching: find.text('可能偏热'),
      ),
      findsOneWidget,
      reason: '今天手动卡显示冷热结论（fitLabel）',
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('outfit-manual-badge')),
        matching: find.text('手动'),
      ),
      findsOneWidget,
      reason: '手动套显示「手动」徽标',
    );
    expect(find.byKey(const Key('outfit-manual-hint')), findsOneWidget);
    expect(find.text(kManualOutfitHint), findsOneWidget);
    expect(find.text('手动搭配'), findsNothing, reason: '不再用固定「手动搭配」冒充冷热结论');
    expect(find.text('保暖 0.49 clo'), findsOneWidget);
    expect(find.textContaining('厚羽绒服'), findsWidgets);
    expect(find.byKey(const Key('outfit-weather-now')), findsOneWidget);
    expect(find.byKey(const Key('outfit-lock-status')), findsNothing);
    expect(
      (await OutfitRepository(db).today(outfitDateKey(now)))!.isManual,
      isTrue,
    );

    // 重启（pumpHome 用新 ProviderScope）：手动套/结论/徽标/保暖值仍在。
    await pumpHome(tester, weather: warm);
    await scrollTo(tester, find.byKey(const Key('outfit-fit-badge')));
    expect(
      find.descendant(
        of: find.byKey(const Key('outfit-fit-badge')),
        matching: find.text('可能偏热'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('outfit-manual-badge')),
        matching: find.text('手动'),
      ),
      findsOneWidget,
    );
    expect(find.byKey(const Key('outfit-manual-hint')), findsOneWidget);
    expect(find.text('保暖 0.49 clo'), findsOneWidget);
    expect(find.textContaining('厚羽绒服'), findsWidgets);
    final manualAfter = await containerOf(tester).read(manualOutfitProvider.future);
    expect(manualAfter, isNotNull);
    expect(manualAfter!.fitLabel, '可能偏热');
    expect(
      (await OutfitRepository(db).today(outfitDateKey(now)))!.isManual,
      isTrue,
      reason: '重启后仍是同一套手动搭配，不被推荐覆盖',
    );
    expect(tester.takeException(), isNull);
  });

  // ---------------------------------------------------------------------------
  // 5. 今日安排：Mochi 行 / 逾期标签 / 今天|明天 / 快速添加 / 勾选 / 编辑
  // ---------------------------------------------------------------------------

  testWidgets('今日安排：28dp 图标块行、逾期标签（明天 B2）、今天/明天切换、快速添加/勾选/编辑/查看全部', (
    tester,
  ) async {
    final todos = TodoRepository(db, clock: () => now);
    final overdueId = await todos.add(
      title: '逾期作业',
      dueAt: todoMs(DateTime(2026, 12, 27, 9)),
      priority: 2,
    );
    final todayId = await todos.add(
      title: '提交算法作业',
      dueAt: todoMs(DateTime(2026, 12, 28, 18)),
      priority: 1,
    );

    await pumpHome(tester);
    await scrollTo(tester, find.byKey(const Key('home-todo-card')));

    // 课程行：28dp 蓝 calendar 块 + 标题 + 08:00 · 综合楼 201 + 节次徽标。
    final slots = await ScheduleRepository(db).all();
    final mathId = slots.firstWhere((s) => s.title == '高等数学 A1').id;
    final mathRow = find.byKey(Key('home-agenda-course-$mathId'));
    expect(mathRow, findsOneWidget);
    expect(
      tester
          .widget<MochiIconBlock>(
            find.descendant(of: mathRow, matching: find.byType(MochiIconBlock)),
          )
          .size,
      28,
    );
    expect(
      find.descendant(of: mathRow, matching: find.text('高等数学 A1')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: mathRow, matching: find.text('08:00')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: mathRow, matching: find.text('综合楼 201')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: mathRow, matching: find.text('第 1–2 节')),
      findsOneWidget,
    );

    // 待办行：48dp 勾选热区内的 28dp 绿块；逾期文案；到期后缀；优先级徽标。
    final overdueCheck = find.byKey(Key('home-todo-check-$overdueId'));
    expect(overdueCheck, findsOneWidget);
    expect(
      tester
          .widget<MochiIconBlock>(
            find.descendant(
              of: overdueCheck,
              matching: find.byType(MochiIconBlock),
            ),
          )
          .size,
      28,
    );
    expect(
      tester.widget<Text>(find.byKey(Key('home-todo-due-$overdueId'))).data,
      contains('已逾期 ·'),
    );
    expect(find.byKey(Key('home-todo-priority-$overdueId')), findsOneWidget);
    expect(
      find.byKey(Key('home-agenda-overdue-tag-$overdueId')),
      findsNothing,
      reason: '今天视图不加已逾期标签',
    );
    expect(
      tester.widget<Text>(find.byKey(Key('home-todo-due-$todayId'))).data,
      '今天 18:00',
    );
    expect(find.text('到期'), findsOneWidget, reason: '副文视觉为「今天 18:00 到期」');
    expect(find.byKey(const Key('home-todo-empty')), findsNothing);

    // 切到明天：只读（无勾选/无快速添加），B2 今天到期 → 出现「已逾期」标签。
    await scrollTo(tester, find.byKey(const Key('home-agenda-tab-tomorrow')));
    await tester.tap(find.byKey(const Key('home-agenda-tab-tomorrow')));
    await tester.pumpAndSettle();
    expect(find.text('大学物理'), findsOneWidget);
    expect(find.text('高等数学 A1'), findsNothing);
    expect(find.byKey(Key('home-todo-check-$todayId')), findsNothing);
    expect(find.byKey(Key('home-todo-quick-add-field')), findsNothing);
    expect(find.byKey(Key('home-agenda-overdue-tag-$todayId')), findsOneWidget);
    expect(
      find.byKey(Key('home-agenda-overdue-tag-$overdueId')),
      findsNothing,
      reason: '已逾期文案自带前缀，不重复加标签',
    );
    // 只读行点标题不弹编辑。
    await scrollTo(tester, find.text('提交算法作业'));
    await tester.tap(find.text('提交算法作业'));
    await tester.pumpAndSettle();
    expect(find.byType(TodoEditorSheet), findsNothing);

    // 切回今天：快速添加。
    await scrollTo(tester, find.byKey(const Key('home-agenda-tab-today')));
    await tester.tap(find.byKey(const Key('home-agenda-tab-today')));
    await tester.pumpAndSettle();
    expect(find.text('高等数学 A1'), findsOneWidget);

    await scrollTo(tester, find.byKey(const Key('home-todo-quick-add-field')));
    await tester.enterText(
      find.byKey(const Key('home-todo-quick-add-field')),
      '买牛奶',
    );
    await tester.tap(find.byKey(const Key('home-todo-quick-add-button')));
    await tester.pumpAndSettle();
    final all = await db.select(db.todos).get();
    final milk = all.firstWhere((t) => t.title == '买牛奶');
    expect(milk.done, isFalse);
    expect(milk.dueAt, todoMs(DateTime(2026, 12, 28)));
    expect(find.text('买牛奶'), findsOneWidget);
    expect(find.byKey(Key('home-todo-check-${milk.id}')), findsOneWidget);

    // 点图标块完成。
    await scrollTo(tester, find.byKey(Key('home-todo-check-${milk.id}')));
    await tester.tap(find.byKey(Key('home-todo-check-${milk.id}')));
    await tester.pumpAndSettle();
    expect(
      (await db.select(db.todos).get()).firstWhere((t) => t.id == milk.id).done,
      isTrue,
    );
    expect(find.text('买牛奶'), findsNothing);

    // 整行可点编辑（打开待办编辑弹层 → 取消）。
    await scrollTo(tester, find.text('提交算法作业'));
    await tester.tap(find.text('提交算法作业'));
    await tester.pumpAndSettle();
    expect(find.byType(TodoEditorSheet), findsOneWidget);
    expect(find.byKey(const Key('todo-title-field')), findsOneWidget);
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(find.byType(TodoEditorSheet), findsNothing);

    // 「查看全部」进入待办页（无壳层时回退 push）。
    await scrollTo(tester, find.byKey(const Key('home-todo-view-all')));
    await tester.tap(find.byKey(const Key('home-todo-view-all')));
    await tester.pumpAndSettle();
    expect(find.byType(TodoPage), findsOneWidget);
  });

  // ---------------------------------------------------------------------------
  // 6. 尺寸：360×800 / 320×480 首屏与滚动到底均无 overflow
  // ---------------------------------------------------------------------------

  for (final size in const [Size(360, 800), Size(320, 480)]) {
    final label = '${size.width.toInt()}×${size.height.toInt()}';
    testWidgets('$label：首屏与滚动到底均无 overflow', (tester) async {
      await pumpHome(tester, size: size);
      expect(tester.takeException(), isNull, reason: '$label 首屏不应 overflow');
      expect(find.byKey(const Key('weather-now')), findsOneWidget);

      await scrollTo(
        tester,
        find.byKey(const Key('outfit-feedback-slightlyCold')),
      );
      expect(tester.takeException(), isNull, reason: '$label 穿搭卡不应 overflow');

      await scrollTo(tester, find.byKey(const Key('home-todo-view-all')));
      expect(tester.takeException(), isNull, reason: '$label 待办卡不应 overflow');
    });
  }

  testWidgets('420×950：PE 三枚 ChoiceChip 同一行；首屏无 overflow', (tester) async {
    await pumpHome(tester, size: const Size(420, 950));
    expect(tester.takeException(), isNull);
    final none = find.widgetWithText(ChoiceChip, '今天没体育课');
    final indoor = find.widgetWithText(ChoiceChip, '体育课 · 室内');
    final outdoor = find.widgetWithText(ChoiceChip, '体育课 · 室外');
    expect(none, findsOneWidget);
    expect(indoor, findsOneWidget);
    expect(outdoor, findsOneWidget);
    expect(tester.getTopLeft(indoor).dy, tester.getTopLeft(none).dy);
    expect(tester.getTopLeft(outdoor).dy, tester.getTopLeft(none).dy);
  });

  // ---------------------------------------------------------------------------
  // 7. WeatherCard 五态（Mochi hero 映射）
  // ---------------------------------------------------------------------------

  group('WeatherCard（Mochi hero）', () {
    Future<void> pumpCard(
      WidgetTester tester,
      WeatherLoadResult result, {
      String cityName = '大连·凌水',
      VoidCallback? onRetry,
      ThemeData? theme,
    }) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme ?? AppTheme.light(),
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: WeatherCard(
                result: result,
                cityName: cityName,
                onRetry: onRetry,
                now: DateTime(2026, 12, 28, 20),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    MergedWeather merged({
      WeatherSourceMode mode = WeatherSourceMode.dual,
      List<HourlyPoint>? hours,
    }) => MergedWeather(
      hours:
          hours ??
          [
            HourlyPoint(
              localTime: DateTime(2026, 12, 28, 8),
              tempC: -6,
              feelsC: -10,
              humidityPct: 45,
              windScale: 2,
              windSpeedMs: 4,
              precipProbPct: 10,
              weatherCode: 0,
              condition: '晴',
            ),
            HourlyPoint(
              localTime: DateTime(2026, 12, 28, 12),
              tempC: -4,
              feelsC: -8,
              humidityPct: 45,
              windScale: 4,
              windSpeedMs: 6,
              precipProbPct: 65,
              weatherCode: 3,
              condition: '阴',
            ),
            HourlyPoint(
              localTime: DateTime(2026, 12, 28, 18),
              tempC: -5,
              feelsC: -9,
              humidityPct: 45,
              windScale: 3,
              windSpeedMs: 5,
              precipProbPct: 20,
              weatherCode: 61,
              condition: '雨',
            ),
          ],
      feelsUsed: -10,
      feelsRef: -10,
      feelsQw: -10,
      sourceDelta: 0,
      tempDelta: 0,
      confidence: Confidence.high,
      mode: mode,
      notes: const [],
    );

    testWidgets('fresh：kicker=weather-now、当前气温/现象、分时段体感、双源/降水、无角标', (
      tester,
    ) async {
      await pumpCard(
        tester,
        WeatherLoadResult(
          status: WeatherLoadStatus.fresh,
          weather: merged(),
          age: Duration.zero,
        ),
      );
      expect(
        tester.widget<Text>(find.byKey(const Key('weather-now'))).data,
        '大连·凌水 · 天气 · 雨 · 4 级风',
      );
      expect(find.text('-5°'), findsOneWidget);
      expect(find.text('雨'), findsOneWidget);
      expect(find.text('体感 -10° · 早 -10 / 午 -8 / 晚 -9'), findsOneWidget);
      expect(find.text('降水 65%'), findsOneWidget);
      expect(find.text('双源校验'), findsOneWidget);
      expect(find.text('单源'), findsNothing);
      expect(find.textContaining('缓存'), findsNothing);
      expect(find.text('刷新'), findsNothing);
    });

    testWidgets('cachedFresh：角标说明缓存时效；提示 + 刷新入口；无分时段时退回气温范围', (tester) async {
      await pumpCard(
        tester,
        WeatherLoadResult(
          status: WeatherLoadStatus.cachedFresh,
          weather: merged(
            hours: [
              HourlyPoint(
                localTime: DateTime(2026, 12, 28, 12),
                tempC: -4,
                feelsC: -8,
                humidityPct: 45,
                windScale: 3,
                windSpeedMs: 5,
                precipProbPct: 20,
              ),
              HourlyPoint(
                localTime: DateTime(2026, 12, 28, 18),
                tempC: -5,
                feelsC: -9,
                humidityPct: 45,
                windScale: 3,
                windSpeedMs: 5,
                precipProbPct: 20,
                weatherCode: 61,
                condition: '雨',
              ),
            ],
          ),
          age: const Duration(minutes: 30),
          userMessage: '网络不稳定，稍后重试',
        ),
        onRetry: () {},
      );
      expect(find.textContaining('缓存'), findsOneWidget);
      expect(find.textContaining('30 分钟'), findsOneWidget);
      expect(find.textContaining('网络不稳定'), findsOneWidget);
      expect(find.text('刷新'), findsOneWidget);
      // 缺早/晚分时段 → 退回「气温 x ~ y ℃」；当前 20 点最近整点为 18 点。
      expect(find.text('体感 -10° · 气温 -5 ~ -4 ℃'), findsOneWidget);
      expect(find.text('-5°'), findsOneWidget);
    });

    testWidgets('单源：显示「单源」+ 精度提示；空态（quotaExhausted/failed）给标题 + 重试', (
      tester,
    ) async {
      await pumpCard(
        tester,
        WeatherLoadResult(
          status: WeatherLoadStatus.fresh,
          weather: merged(mode: WeatherSourceMode.singleOpenMeteo),
          accuracyReduced: true,
          userMessage: '未配置和风天气：当前只用一个数据源，气温精度可能降低',
        ),
        onRetry: () {},
      );
      expect(find.text('单源'), findsOneWidget);
      expect(find.text('双源校验'), findsNothing);
      expect(find.textContaining('精度可能降低'), findsOneWidget);

      await pumpCard(
        tester,
        const WeatherLoadResult(
          status: WeatherLoadStatus.quotaExhausted,
          userMessage: '今日天气查询次数已用完，明天自动恢复',
        ),
        onRetry: () {},
      );
      expect(find.text('今日查询次数已用完'), findsOneWidget);
      expect(find.text('重试'), findsOneWidget);

      await pumpCard(
        tester,
        const WeatherLoadResult(
          status: WeatherLoadStatus.failed,
          userMessage: '网络不稳定，稍后重试',
        ),
        onRetry: () {},
      );
      expect(find.text('天气获取失败'), findsOneWidget);
      expect(find.text('重试'), findsOneWidget);

      await pumpCard(
        tester,
        const WeatherLoadResult(status: WeatherLoadStatus.cachedFresh),
        onRetry: () {},
      );
      expect(find.text('暂无天气数据'), findsOneWidget);
      expect(find.text('重试'), findsOneWidget);
    });
  });
}
