import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/app/app_theme.dart';
import 'package:student_overview/app/design_tokens.dart';
import 'package:student_overview/app/icons/unipage_icons.dart';
import 'package:student_overview/app/providers.dart';
import 'package:student_overview/app/widgets/app_widgets.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/data/repositories/schedule_repository.dart';
import 'package:student_overview/domain/timetable/course_parser.dart';
import 'package:student_overview/domain/timetable/period_times.dart';
import 'package:student_overview/domain/timetable/timetable_entry.dart';
import 'package:student_overview/domain/timetable/week_mask.dart';
import 'package:student_overview/features/guide/guide_anchors.dart';
import 'package:student_overview/features/timetable/timetable_page.dart';

/// R28 阶段二 2B：课表（A）动作与布局验收。
///
/// 覆盖：顶栏 2 pill（学期设置 / 导入课表）+ `⋯`（只放清空课表，红字 +
/// 二次确认）；大标题 + 今天 | 周；今天视图；学期进度卡（有/无开学日）；
/// 320 / 360 / 390 布局与字号；暗色；`?` 帮助弹层；引导锚点。
void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase.forTesting(NativeDatabase.memory()));
  tearDown(() => db.close());

  String dateOnly(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  /// 让「今天」落在第 [week] 周（1 = 本周是第 1 周）。
  String startForWeek(int week) {
    final monday = mondayOfWeek(DateTime.now());
    return dateOnly(monday.subtract(Duration(days: (week - 1) * 7)));
  }

  String dayLabel(int weekday) => '周${'一二三四五六日'[weekday - 1]}';

  Future<void> pumpPage(
    WidgetTester tester, {
    Size size = const Size(390, 844),
    bool dark = false,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [dbProvider.overrideWithValue(db)],
        child: MaterialApp(
          theme: dark ? AppTheme.dark() : AppTheme.light(),
          home: const TimetablePage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// 两门课：今天 10:05 大学英语（3–4 节），另一天 08:00 高等数学（1–2 节）。
  Future<void> seedSemester({required String start, int maxWeek = 19}) async {
    final p = kDefaultPeriodTimes;
    final today = DateTime.now().weekday;
    final otherDay = today == 1 ? 2 : 1;
    await ScheduleRepository(db).replaceAllDetailed(
      slots: [
        TimetableSlotDraft(
          course: ParsedCourse(
            weekday: today,
            startMin: 10 * 60 + 5,
            endMin: 11 * 60 + 40,
            title: '大学英语',
            location: '文科楼 305',
          ),
          fromPeriod: 3,
          toPeriod: 4,
        ),
        TimetableSlotDraft(
          course: ParsedCourse(
            weekday: otherDay,
            startMin: p[0].startMin,
            endMin: p[1].endMin,
            title: '高等数学',
            location: '综合楼 201',
          ),
          fromPeriod: 1,
          toPeriod: 2,
        ),
      ],
      semesterStart: start,
      maxWeek: maxWeek,
    );
  }

  testWidgets('顶栏：? 在左上、2 pill + ⋯、无顶栏清空；引导锚点都在', (tester) async {
    await seedSemester(start: startForWeek(3));
    await pumpPage(tester);

    final help = find.byKey(const ValueKey('app-help-button'));
    expect(help, findsOneWidget);
    expect(tester.getCenter(help).dx, lessThan(390 / 2), reason: '? 在左上');

    for (final key in const [
      'semester-settings-entry',
      'semester-settings',
      'import-action',
      'timetable-more',
    ]) {
      expect(find.byKey(ValueKey(key)), findsOneWidget, reason: key);
    }
    expect(find.byType(MochiPillButton), findsNWidgets(2), reason: '顶栏恰好 2 个 pill');
    expect(find.byType(MochiCircleIconButton), findsOneWidget, reason: '⋯ 圆按钮');
    expect(find.byTooltip('学期设置'), findsOneWidget);
    expect(find.byTooltip('导入课表'), findsOneWidget);
    expect(find.byTooltip('更多'), findsOneWidget);
    expect(
      find.byTooltip('清空课表'),
      findsNothing,
      reason: '清空已收进 ⋯，顶栏不再有清空按钮',
    );
    expect(find.byKey(const ValueKey('timetable-clear-menu-item')), findsNothing);
    // 390 宽显示完整标签与品牌名。
    expect(
      find.descendant(of: find.byType(AppBar), matching: find.text('Unipage')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.text('学期设置'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: find.byType(AppBar), matching: find.text('导入课表')),
      findsOneWidget,
    );

    // 引导锚点：导入 pill + 主体都挂着，导入在右半屏。
    final ids = tester
        .widgetList<GuideAnchor>(find.byType(GuideAnchor))
        .map((a) => a.id)
        .toList();
    expect(
      ids,
      containsAll([GuideAnchorIds.timetableImport, GuideAnchorIds.timetableBody]),
    );
    final importRect = GuideAnchors.rectOf(GuideAnchorIds.timetableImport);
    expect(importRect, isNotNull);
    expect(importRect!.center.dx, greaterThan(390 / 2));
    expect(GuideAnchors.rectOf(GuideAnchorIds.timetableBody), isNotNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('⋯ 只放「清空课表」（红字 + trash）；取消不清库、确认清库并回空态', (tester) async {
    await seedSemester(start: startForWeek(3));
    await pumpPage(tester);
    final repo = ScheduleRepository(db);
    expect(await repo.all(), hasLength(2));

    await tester.tap(find.byKey(const ValueKey('timetable-more')));
    await tester.pumpAndSettle();

    // 菜单只有一项「清空课表」：红字 + 垃圾桶图标。
    expect(
      find.byWidgetPredicate((w) => w is PopupMenuItem),
      findsOneWidget,
      reason: '⋯ 菜单只放一项',
    );
    expect(
      find.byKey(const ValueKey('timetable-clear-menu-item')),
      findsOneWidget,
    );
    expect(find.text('清空课表'), findsOneWidget);
    final itemText = tester.widget<Text>(find.text('清空课表'));
    expect(itemText.style?.color, AppSemanticColors.light.redInk, reason: '危险红字');
    expect(find.byIcon(UnipageIcons.trash), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('timetable-clear-menu-item')));
    await tester.pumpAndSettle();
    expect(find.text('清空课表？'), findsOneWidget, reason: '红色二次确认弹窗');
    expect(find.byKey(const ValueKey('timetable-clear-confirm')), findsOneWidget);
    expect(find.byKey(const ValueKey('timetable-clear-cancel')), findsOneWidget);

    // 取消：不清库、页面还在。
    await tester.tap(find.byKey(const ValueKey('timetable-clear-cancel')));
    await tester.pumpAndSettle();
    expect(await repo.all(), hasLength(2), reason: '取消不清库');
    expect(find.text('还没有课表'), findsNothing);
    expect(find.text('大学英语'), findsOneWidget);

    // 再来一次 → 确认清空 → 库空 + 空态。
    await tester.tap(find.byKey(const ValueKey('timetable-more')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('timetable-clear-menu-item')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('timetable-clear-confirm')));
    await tester.pumpAndSettle();
    expect(await repo.all(), isEmpty, reason: '确认后清空 schedule_slots');
    expect(find.text('还没有课表'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('import-screenshot-empty')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('学期设置 pill：打开弹窗、保存落库；取消不改库', (tester) async {
    final start16 = startForWeek(16);
    final start15 = startForWeek(15);
    await seedSemester(start: start16, maxWeek: 19);
    await pumpPage(tester);
    final repo = ScheduleRepository(db);
    expect(find.text('第 16 周 · 本周'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('semester-settings')));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('学期设置'),
      ),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('semester-settings-start')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('semester-settings-max-week')),
      findsOneWidget,
    );

    await tester.enterText(
      find.byKey(const ValueKey('semester-settings-start')),
      start15,
    );
    await tester.enterText(
      find.byKey(const ValueKey('semester-settings-max-week')),
      '18',
    );
    await tester.tap(find.byKey(const ValueKey('semester-settings-save')));
    await tester.pumpAndSettle();

    final saved = await repo.semesterInfo();
    expect(saved.start, start15);
    expect(saved.maxWeek, 18);
    expect(find.text('第 15 周 · 本周'), findsOneWidget);

    // 取消：不改库。
    await tester.tap(find.byKey(const ValueKey('semester-settings')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('semester-settings-start')),
      start16,
    );
    await tester.enterText(
      find.byKey(const ValueKey('semester-settings-max-week')),
      '19',
    );
    await tester.tap(find.byKey(const ValueKey('semester-settings-cancel')));
    await tester.pumpAndSettle();
    final kept = await repo.semesterInfo();
    expect(kept.start, start15, reason: '取消不改库');
    expect(kept.maxWeek, 18);
    expect(find.text('第 15 周 · 本周'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('导入 pill：打开导入菜单（截图 / 文件两项）并可关闭', (tester) async {
    await seedSemester(start: startForWeek(3));
    await pumpPage(tester);

    await tester.tap(find.byKey(const ValueKey('import-action')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('import-screenshot-item')), findsOneWidget);
    expect(find.byKey(const ValueKey('import-file-item')), findsOneWidget);
    expect(find.byType(ListTile), findsNWidgets(2));
    expect(find.text('从截图导入（OCR）'), findsOneWidget);
    expect(find.text('从文件导入（PDF / Excel / ICS）'), findsOneWidget);

    await tester.tapAt(const Offset(8, 8));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('import-screenshot-item')), findsNothing);
    expect(find.text('大学英语'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('今天 | 周：默认周；切今天列今天的课；点课可编辑；切回周恢复网格', (tester) async {
    await seedSemester(start: startForWeek(3));
    await pumpPage(tester);
    final today = DateTime.now().weekday;

    expect(find.byKey(const ValueKey('timetable-view-week')), findsOneWidget);
    expect(find.byKey(const ValueKey('timetable-view-today')), findsOneWidget);
    expect(
      find.byKey(ValueKey('cell-$today-1')),
      findsOneWidget,
      reason: '默认周视图：网格在',
    );
    expect(find.byKey(const ValueKey('timetable-today-list')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('timetable-view-today')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('timetable-today-list')), findsOneWidget);
    expect(find.byKey(const ValueKey('timetable-today-empty')), findsNothing);
    expect(
      find.byKey(ValueKey('cell-$today-1')),
      findsNothing,
      reason: '今天视图不画网格',
    );
    expect(find.text('大学英语'), findsOneWidget);
    expect(find.text('高等数学'), findsNothing, reason: '今天只列今天的课');
    expect(
      find.byWidgetPredicate(
        (w) =>
            w.key is ValueKey<String> &&
            (w.key as ValueKey<String>).value.startsWith('timetable-today-slot-'),
      ),
      findsOneWidget,
    );
    // 今天视图仍保留周切换与学期卡。
    expect(find.byKey(const ValueKey('week-prev')), findsOneWidget);
    expect(find.byKey(const ValueKey('week-picker')), findsOneWidget);
    expect(find.byKey(const ValueKey('week-next')), findsOneWidget);
    expect(find.byKey(const ValueKey('timetable-semester-card')), findsOneWidget);
    // 今天视图也能翻周：翻到第 4 周，今天的课仍按周次过滤显示。
    await tester.tap(find.byKey(const ValueKey('week-next')));
    await tester.pumpAndSettle();
    expect(find.text('第 4 周'), findsOneWidget, reason: '今天视图可切周');
    expect(find.byKey(const ValueKey('timetable-today-list')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('week-prev')));
    await tester.pumpAndSettle();
    expect(find.text('第 3 周 · 本周'), findsOneWidget);

    // 点课程可编辑（复用 _edit 弹层，既有 key 保留）。
    await tester.tap(find.text('大学英语'));
    await tester.pumpAndSettle();
    expect(find.text('改这节课'), findsOneWidget);
    expect(find.byKey(const ValueKey('week-summary')), findsOneWidget);
    await tester.tapAt(const Offset(8, 8));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('timetable-today-list')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('timetable-view-week')));
    await tester.pumpAndSettle();
    expect(find.byKey(ValueKey('cell-$today-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('timetable-today-list')), findsNothing);
    expect(find.text('大学英语'), findsOneWidget, reason: '周视图里课块仍显示');
    expect(find.text('高等数学'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('今天无课：空态 + 加课入口 + 学期卡', (tester) async {
    final p = kDefaultPeriodTimes;
    final today = DateTime.now().weekday;
    final otherDay = today == 1 ? 2 : 1;
    await ScheduleRepository(db).replaceAllDetailed(
      slots: [
        TimetableSlotDraft(
          course: ParsedCourse(
            weekday: otherDay,
            startMin: p[0].startMin,
            endMin: p[1].endMin,
            title: '高等数学',
            location: '综合楼 201',
          ),
          fromPeriod: 1,
          toPeriod: 2,
        ),
      ],
      semesterStart: startForWeek(3),
      maxWeek: 19,
    );
    await pumpPage(tester);

    await tester.tap(find.byKey(const ValueKey('timetable-view-today')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('timetable-today-empty')), findsOneWidget);
    expect(find.text('今天没课'), findsOneWidget);
    expect(find.byKey(const ValueKey('timetable-today-list')), findsNothing);
    expect(find.byKey(const ValueKey('timetable-today-add')), findsOneWidget);
    expect(find.byKey(const ValueKey('timetable-semester-card')), findsOneWidget);

    // 点「加一门课」：打开加课面板（真实动作，不是死按钮）。
    await tester.tap(find.byKey(const ValueKey('timetable-today-add')));
    await tester.pumpAndSettle();
    expect(find.text('加一节课'), findsOneWidget);
    await tester.tapAt(const Offset(8, 8));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('timetable-today-empty')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('学期进度卡：真实学期名 + 第 N / M 周 + 进度条 + 本周节数 / 周X N 节', (tester) async {
    final start = startForWeek(3);
    await seedSemester(start: start, maxWeek: 19);
    await pumpPage(tester);

    final card = find.byKey(const ValueKey('timetable-semester-card'));
    expect(card, findsOneWidget);
    final parsed = parseDateOnly(start)!;
    final season = parsed.month >= 2 && parsed.month <= 7 ? '春季' : '秋季';
    expect(
      find.descendant(
        of: card,
        matching: find.text('${parsed.year} $season学期'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: card, matching: find.text('第 3 / 19 周')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: card, matching: find.text('本周 2 节 · 2 门课程')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: card,
        matching: find.text('${dayLabel(DateTime.now().weekday)} 1 节'),
      ),
      findsOneWidget,
    );

    final bar = tester.widget<LinearProgressIndicator>(
      find.descendant(
        of: card,
        matching: find.byKey(const ValueKey('timetable-semester-progress')),
      ),
    );
    expect(bar.value, closeTo(3 / 19, 1e-6));
    expect(tester.takeException(), isNull);
  });

  testWidgets('无开学日：学期卡提示「还没设置开学日」+ 去设置按钮打开学期设置', (tester) async {
    final p = kDefaultPeriodTimes;
    final today = DateTime.now().weekday;
    await ScheduleRepository(db).replaceAllDetailed(
      slots: [
        TimetableSlotDraft(
          course: ParsedCourse(
            weekday: today,
            startMin: p[0].startMin,
            endMin: p[1].endMin,
            title: '大学英语',
            location: '文科楼 305',
          ),
          fromPeriod: 1,
          toPeriod: 2,
        ),
      ],
    );
    await pumpPage(tester);

    final card = find.byKey(const ValueKey('timetable-semester-card'));
    expect(card, findsOneWidget);
    expect(
      find.descendant(of: card, matching: find.text('还没设置开学日')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: card,
        matching: find.byKey(const ValueKey('timetable-semester-setup')),
      ),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('timetable-semester-setup')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('semester-settings-start')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('semester-settings-cancel')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('390 宽：块内字数 ≥ 9.5、无横向滚动；暗色无异常', (tester) async {
    await seedSemester(start: startForWeek(3));
    await pumpPage(tester, size: const Size(390, 844));

    final hScrolls = tester
        .widgetList<SingleChildScrollView>(
          find.byType(SingleChildScrollView),
        )
        .where((w) => w.scrollDirection == Axis.horizontal);
    expect(hScrolls, isEmpty, reason: '390 宽网格不横滚');

    final titleText = tester.widget<Text>(find.text('大学英语'));
    expect(
      titleText.style?.fontSize,
      greaterThanOrEqualTo(10),
      reason: '390 宽块内标题 10–10.5',
    );
    expect(titleText.style?.fontWeight, FontWeight.w600);

    final locationText = tester.widget<Text>(find.text('文科楼 305'));
    expect(
      locationText.style?.fontSize,
      greaterThanOrEqualTo(9.5),
      reason: '地点 9.5',
    );

    final timeTexts = tester
        .widgetList<Text>(find.byType(Text))
        .where((t) => RegExp(r'^\d{2}:\d{2}$').hasMatch(t.data ?? ''))
        .toList();
    expect(timeTexts, isNotEmpty);
    for (final t in timeTexts) {
      expect(
        t.style?.fontSize,
        greaterThanOrEqualTo(9.5),
        reason: '时间字号 ≥ 9.5：${t.data}',
      );
    }
    expect(tester.takeException(), isNull);

    // 暗色：同页无异常、软色块 / 学期卡仍在。
    await pumpPage(tester, size: const Size(390, 844), dark: true);
    expect(find.byKey(const ValueKey('timetable-semester-card')), findsOneWidget);
    expect(find.text('大学英语'), findsOneWidget);
    expect(
      tester.widget<Text>(find.text('大学英语')).style?.fontSize,
      greaterThanOrEqualTo(9.5),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('320×480：网格横滚、首屏/滚动后无 overflow；360×800：不横滚且无 overflow', (tester) async {
    await seedSemester(start: startForWeek(3));

    await pumpPage(tester, size: const Size(320, 480));
    expect(tester.takeException(), isNull, reason: '320×480 首屏不 overflow');
    // 320 宽：2 个 pill 只显示图标（compact），tooltip / 语义仍在。
    expect(
      find.descendant(of: find.byType(AppBar), matching: find.text('学期设置')),
      findsNothing,
      reason: '320 顶栏 pill 降级为只图标',
    );
    expect(
      find.descendant(of: find.byType(AppBar), matching: find.text('导入课表')),
      findsNothing,
    );
    expect(find.byTooltip('学期设置'), findsOneWidget);
    expect(find.byTooltip('导入课表'), findsOneWidget);
    expect(find.byKey(const ValueKey('semester-settings')), findsOneWidget);
    expect(find.byKey(const ValueKey('import-action')), findsOneWidget);
    final h320 = tester
        .widgetList<SingleChildScrollView>(
          find.byType(SingleChildScrollView),
        )
        .where((w) => w.scrollDirection == Axis.horizontal);
    expect(h320, isNotEmpty, reason: '320 宽网格区横向滚动（最小 360）');

    // 纵向滚动到底：学期卡可见、不 overflow。
    await tester.dragFrom(const Offset(160, 380), const Offset(0, -260));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: '320×480 滚动后不 overflow');

    // 今天视图在 320 也不 overflow。
    await tester.tap(find.byKey(const ValueKey('timetable-view-today')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('timetable-today-list')), findsOneWidget);
    expect(tester.takeException(), isNull, reason: '320 今天视图不 overflow');
    await tester.dragFrom(const Offset(160, 380), const Offset(0, -200));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // 360×800：不横滚、首屏与滚动后都不 overflow。
    await pumpPage(tester, size: const Size(360, 800));
    final h360 = tester
        .widgetList<SingleChildScrollView>(
          find.byType(SingleChildScrollView),
        )
        .where((w) => w.scrollDirection == Axis.horizontal);
    expect(h360, isEmpty, reason: '360 宽不横滚');
    expect(tester.takeException(), isNull, reason: '360×800 首屏不 overflow');
    await tester.dragFrom(const Offset(180, 700), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: '360×800 滚动后不 overflow');
  });

  testWidgets('? 打开帮助弹层（page-help-sheet）可用且可关闭', (tester) async {
    await seedSemester(start: startForWeek(3));
    await pumpPage(tester);

    await tester.tap(find.byKey(const ValueKey('app-help-button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('page-help-sheet')), findsOneWidget);
    expect(find.text('课表怎么用'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const ValueKey('help-sheet-close')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('help-sheet-close')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('page-help-sheet')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('空课表：320×480 空态保留原入口文案与 key，可滚不 overflow', (tester) async {
    await pumpPage(tester, size: const Size(320, 480));
    expect(find.text('还没有课表'), findsOneWidget);
    expect(find.byKey(const ValueKey('import-screenshot-empty')), findsOneWidget);
    expect(find.byKey(const ValueKey('import-file-empty')), findsOneWidget);
    expect(find.text('从截图导入（OCR）'), findsOneWidget);
    expect(find.text('从文件导入（PDF / Excel / ICS）'), findsOneWidget);
    expect(find.text('或者手动加一门课'), findsOneWidget);
    expect(tester.takeException(), isNull, reason: '320 空态首屏不 overflow');
    await tester.dragFrom(const Offset(160, 380), const Offset(0, -220));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: '320 空态滚动后不 overflow');
  });
}
