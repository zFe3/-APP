import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/app/app_theme.dart';
import 'package:student_overview/features/guide/guide_controller.dart';
import 'package:student_overview/features/help/help_center_page.dart';
import 'package:student_overview/features/help/help_content.dart';
import 'package:student_overview/features/help/help_sheet.dart';

/// R28 2B 帮助（Mochi 化 + 文案同步）验收：
/// - 帮助数据：8 页齐全、每页 3–6 条、正文 ≤80 字、标题唯一；`fitting` 覆盖
///   试衣间概览/换装/三栏/锁定/保存/换方案/衣柜门/脏衣篓/衣橱；
/// - 帮助中心 8 类主题标题固定、前 7 类 2–4 条、含 fitting 条目、FAQ 5 问；
/// - 旧入口文案清零（我的课表 / 首页专注卡 / 设置里找课表 / 右下角添加待办 /
///   首页长按拖衣服等），且帮助内容不出现「版本」「首页」；
/// - 帮助中心（亮/暗、320×480 / 360×800）：标题「使用帮助」、第一次用？、
///   重看引导、8 类主题、FAQ、fitting 条目；`?` 打开「设置怎么用」；
/// - 8 个 HelpPage 的 `?` 弹层：`page-help-sheet`、标题 `X怎么用`、全部条目 Key、
///   「重看引导 / 知道了」；重看引导关闭弹层并进入 replay 第 1 步。
void main() {
  const topicTitles = <String>[
    '天气与穿搭',
    '衣橱',
    '洗衣·脏衣篓',
    '课表',
    '待办',
    '专注',
    '提醒',
    '常见问题',
  ];
  const faqQuestions = <String>[
    '为什么推荐变了？',
    '课表为什么少了几节？',
    '锁定后还能放进脏衣篓吗？',
    '为什么提醒会晚几分钟？',
    '不填和风 Key 也能用吗？',
  ];
  const oldCopy = <String>[
    '我的课表',
    '首页专注卡',
    '在设置里找课表',
    '设置里找课表',
    '右下角「添加待办」',
    '右上角从左到右是衣柜',
    '首页长按今天穿的衣服',
    '在首页长按',
  ];
  const devTerms = <String>[
    'provider',
    'schema',
    'drift',
    'widget',
    'api',
    'db',
    'json',
    'overlay',
    'repository',
    'riverpod',
    'sql',
  ];

  List<HelpEntry> allEntries() => <HelpEntry>[
    for (final page in HelpPage.values) ...pageHelpEntries[page]!,
    for (final topic in helpCenterTopics) ...topic.entries,
  ];

  String pageText(HelpPage page) => pageHelpEntries[page]!
      .map((e) => '${e.title}\n${e.body}')
      .join('\n');

  group('帮助数据（离线静态）', () {
    test('8 页齐全、每页 3–6 条、标题唯一、正文非空且 ≤80 字；含试衣间', () {
      expect(HelpPage.values, const [
        HelpPage.home,
        HelpPage.fitting,
        HelpPage.timetable,
        HelpPage.todo,
        HelpPage.focus,
        HelpPage.wardrobe,
        HelpPage.laundry,
        HelpPage.settings,
      ]);
      // HelpPage.wardrobe 与衣橱管理页/帮助中心主题名统一为「衣橱」；
      // 「衣柜门」仍指试衣间三栏的右侧入口（fitting 条目中说明）。
      expect(HelpPage.values.map(helpPageTitle).toList(), const [
        '今天',
        '试衣间',
        '课表',
        '待办',
        '专注',
        '衣橱',
        '脏衣篓',
        '设置',
      ]);

      for (final page in HelpPage.values) {
        final entries = pageHelpEntries[page];
        expect(entries, isNotNull, reason: '${page.name} 缺帮助条目');
        expect(
          entries!.length,
          inInclusiveRange(3, 6),
          reason: '${page.name} 每页 3–6 条',
        );
        final titles = <String>{};
        for (final e in entries) {
          expect(e.title.trim(), isNotEmpty, reason: '${page.name} 有空标题');
          expect(e.body.trim(), isNotEmpty, reason: '${page.name}/${e.title} 空正文');
          expect(
            e.body.length,
            lessThanOrEqualTo(80),
            reason: '${page.name}/${e.title} 正文过长（${e.body.length}）',
          );
          expect(
            titles.add(e.title),
            isTrue,
            reason: '${page.name} 条目标题重复：${e.title}',
          );
        }
      }
    });

    test('fitting 帮助覆盖：试衣间概览/换装进三栏/锁定只读/保存手动搭配/换个方案/衣柜门/脏衣篓/衣橱', () {
      final text = pageText(HelpPage.fitting);
      for (final keyword in const [
        '试衣间概览',
        '换装',
        '三栏',
        '锁定',
        '保存手动搭配',
        '换个方案',
        '衣柜门',
        '脏衣篓',
        '衣橱',
      ]) {
        expect(text, contains(keyword), reason: 'fitting 帮助应覆盖「$keyword」');
      }
    });

    test('helpCenterTopics：8 类标题固定、前 7 类 2–4 条、含 fitting 条目、FAQ 5 问', () {
      expect(helpCenterTopics, hasLength(8));
      expect(
        helpCenterTopics.map((t) => t.title).toList(),
        topicTitles,
        reason: '8 类主题标题与顺序固定',
      );
      for (final topic in helpCenterTopics.take(7)) {
        expect(
          topic.entries.length,
          inInclusiveRange(2, 4),
          reason: '${topic.title} 每类 2–4 条',
        );
        for (final e in topic.entries) {
          expect(e.title.trim(), isNotEmpty);
          expect(e.body.trim(), isNotEmpty);
        }
      }
      final faq = helpCenterTopics.last;
      expect(faq.title, '常见问题');
      expect(faq.entries.length, greaterThanOrEqualTo(4));
      expect(faq.entries.map((e) => e.title).toSet(), containsAll(faqQuestions));

      // fitting 条目并入「天气与穿搭」「衣柜」，复用 pageHelpEntries[fitting]。
      final fitting = pageHelpEntries[HelpPage.fitting]!;
      final topicEntryTitles = helpCenterTopics
          .expand((t) => t.entries)
          .map((e) => e.title)
          .toSet();
      expect(
        topicEntryTitles.intersection(fitting.map((e) => e.title).toSet()),
        isNotEmpty,
        reason: '帮助中心应含试衣间条目',
      );
      for (final title in const ['试衣间概览', '换装进三栏编辑', '锁定后只读']) {
        expect(topicEntryTitles, contains(title), reason: '帮助中心应含「$title」');
      }
    });

    test('旧入口文案清零；不出现「版本」「首页」；不含开发术语', () {
      for (final e in allEntries()) {
        final text = '${e.title}\n${e.body}';
        for (final old in oldCopy) {
          expect(
            text.contains(old),
            isFalse,
            reason: '帮助「${e.title}」出现旧入口文案「$old」',
          );
        }
        expect(
          text.contains('版本'),
          isFalse,
          reason: '帮助文案不应出现版本（关于页才显示版本）：${e.title}',
        );
        expect(
          text.contains('首页'),
          isFalse,
          reason: '帮助文案应使用「今天页」而不是「首页」：${e.title}',
        );
        final lower = text.toLowerCase();
        for (final word in devTerms) {
          expect(
            lower.contains(word),
            isFalse,
            reason: '帮助「${e.title}」出现开发术语「$word」',
          );
        }
      }
      for (final topic in helpCenterTopics) {
        expect(topic.title, isNot(contains('版本')));
        for (final old in oldCopy) {
          expect(topic.title.contains(old), isFalse);
        }
      }
    });

    test('新版入口关键词覆盖：今天 / 课表 / 待办 / 设置 / 脏衣篓 / 常见问题', () {
      final home = pageText(HelpPage.home);
      for (final keyword in const [
        '进入试衣间',
        '有点冷',
        '正好',
        '有点热',
        '今天 | 明天',
        '专注小条',
        '今天/试衣间/课表/待办/设置',
      ]) {
        expect(home, contains(keyword), reason: '今天帮助应覆盖「$keyword」');
      }

      final timetable = pageText(HelpPage.timetable);
      for (final keyword in const ['底栏', '导入课表', '学期设置', '⋯', '清空课表']) {
        expect(timetable, contains(keyword), reason: '课表帮助应覆盖「$keyword」');
      }

      final todo = pageText(HelpPage.todo);
      for (final keyword in const ['右上角「＋」', '专注小条', '今天', '接下来', '已完成', '今天」页']) {
        expect(todo, contains(keyword), reason: '待办帮助应覆盖「$keyword」');
      }

      final focus = pageText(HelpPage.focus);
      for (final keyword in const ['待办页顶部小条', '开始', '25 分钟']) {
        expect(focus, contains(keyword), reason: '专注帮助应覆盖「$keyword」');
      }

      final settings = pageText(HelpPage.settings);
      for (final keyword in const [
        '当前城市',
        '使用当前位置',
        '每日晨报提醒',
        '提醒权限',
        '锁定换装提醒',
        '暂未开放',
        '天气源',
        '和风天气 Key',
        '重看新手引导',
        '使用帮助中心',
        '关于 Unipage',
      ]) {
        expect(settings, contains(keyword), reason: '设置帮助应覆盖「$keyword」');
      }

      final laundry = pageText(HelpPage.laundry);
      for (final keyword in const [
        '两段状态',
        '洗衣服',
        '晾晒天数',
        '衣橱',
        '放进脏衣篓',
        '锁定后也能放',
      ]) {
        expect(laundry, contains(keyword), reason: '脏衣篓帮助应覆盖「$keyword」');
      }

      final wardrobe = pageText(HelpPage.wardrobe);
      for (final keyword in const ['右下角「添加」', '更多', '放进脏衣篓', '洗衣服']) {
        expect(wardrobe, contains(keyword), reason: '衣柜帮助应覆盖「$keyword」');
      }

      final faq = helpCenterTopics.last.entries
          .map((e) => '${e.title}\n${e.body}')
          .join('\n');
      for (final keyword in const [
        '锁定这套',
        '课表 Tab',
        '学期设置',
        '衣橱「更多」',
        '锁定后还能放进脏衣篓',
        '提醒权限',
        '和风天气 Key',
      ]) {
        expect(faq, contains(keyword), reason: '常见问题应覆盖「$keyword」');
      }
    });
  });

  Future<void> pumpHelpCenter(
    WidgetTester tester, {
    Size size = const Size(360, 800),
    ThemeData? theme,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: theme ?? AppTheme.light(),
          home: const HelpCenterPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> pumpHelpHost(
    WidgetTester tester,
    HelpPage page, {
    Size size = const Size(360, 800),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  key: const ValueKey('open-page-help'),
                  onPressed: () async {
                    await showPageHelp(context, page);
                  },
                  child: const Text('打开帮助'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('open-page-help')));
    await tester.pumpAndSettle();
  }

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  group('帮助中心页面', () {
    testWidgets('亮色 360×800：使用帮助 / 第一次用？/ 8 类主题 / FAQ / 试衣间条目；无版本/旧入口', (
      tester,
    ) async {
      await pumpHelpCenter(tester);

      expect(find.byKey(const ValueKey('help-center-page')), findsOneWidget);
      expect(find.text('使用帮助'), findsOneWidget);
      expect(find.text('第一次用？'), findsOneWidget);
      expect(find.byKey(const ValueKey('help-center-replay-guide')), findsOneWidget);
      expect(find.text('功能目录'), findsOneWidget);
      expect(find.byKey(const ValueKey('app-help-button')), findsOneWidget);

      for (var i = 0; i < topicTitles.length; i++) {
        final card = find.byKey(ValueKey('help-topic-$i'));
        await tester.scrollUntilVisible(
          card,
          240,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(card, findsOneWidget, reason: '缺少主题卡：${topicTitles[i]}');
        expect(find.text(topicTitles[i]), findsOneWidget);
        expect(tester.takeException(), isNull);
      }

      // 常见问题 5 条 + 试衣间条目（并入天气与穿搭/衣柜）。
      final faqEntryKeys = find.byWidgetPredicate(
        (w) =>
            w.key is ValueKey<String> &&
            (w.key! as ValueKey<String>).value.startsWith('help-topic-7-entry-'),
      );
      expect(faqEntryKeys, findsNWidgets(faqQuestions.length));
      for (final q in faqQuestions) {
        expect(find.text(q), findsOneWidget, reason: '常见问题缺：$q');
      }
      expect(find.text('试衣间概览'), findsOneWidget);
      expect(find.text('换装进三栏编辑'), findsOneWidget);
      expect(find.text('锁定后只读'), findsOneWidget);

      // 帮助中心保持无版本号；旧入口清零。
      expect(find.textContaining('版本'), findsNothing);
      expect(find.textContaining('0.4'), findsNothing);
      expect(find.textContaining('首页'), findsNothing);
      for (final old in oldCopy) {
        expect(find.textContaining(old), findsNothing, reason: '帮助中心不应出现「$old」');
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('帮助中心 ? → 设置怎么用弹层；重看引导 → replay 第 1 步', (tester) async {
      await pumpHelpCenter(tester);

      await tester.tap(find.byKey(const ValueKey('app-help-button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('page-help-sheet')), findsOneWidget);
      expect(find.text('设置怎么用'), findsOneWidget);
      await tapVisible(tester, find.byKey(const ValueKey('help-sheet-close')));
      expect(find.byKey(const ValueKey('page-help-sheet')), findsNothing);

      final container = ProviderScope.containerOf(
        tester.element(find.byType(HelpCenterPage)),
      );
      expect(container.read(guideControllerProvider), isNull);
      await tester.tap(find.byKey(const ValueKey('help-center-replay-guide')));
      await tester.pumpAndSettle();
      final session = container.read(guideControllerProvider);
      expect(session, isNotNull, reason: '重看引导应开启 replay 会话');
      expect(session!.stepIndex, 0);
      expect(session.replay, isTrue, reason: '帮助中心入口是重放模式');
      expect(tester.takeException(), isNull);
    });

    for (final size in const [Size(320, 480), Size(360, 800)]) {
      testWidgets(
        '${size.width.toInt()}×${size.height.toInt()}：帮助中心可滚动/无 overflow；? 弹层可开合',
        (tester) async {
          await pumpHelpCenter(tester, size: size);
          expect(tester.takeException(), isNull);

          await tester.scrollUntilVisible(
            find.byKey(const ValueKey('help-topic-7')),
            280,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          expect(find.text('常见问题'), findsOneWidget);
          expect(tester.takeException(), isNull);

          await tester.tap(find.byKey(const ValueKey('app-help-button')));
          await tester.pumpAndSettle();
          expect(find.byKey(const ValueKey('page-help-sheet')), findsOneWidget);
          expect(find.text('设置怎么用'), findsOneWidget);
          expect(tester.takeException(), isNull);
          await tapVisible(tester, find.byKey(const ValueKey('help-sheet-close')));
          expect(find.byKey(const ValueKey('page-help-sheet')), findsNothing);
          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets('暗色：帮助中心 + 设置帮助弹层可渲染、无异常', (tester) async {
      await pumpHelpCenter(tester, theme: AppTheme.dark());
      expect(
        Theme.of(tester.element(find.byType(HelpCenterPage))).brightness,
        Brightness.dark,
      );
      expect(tester.takeException(), isNull);

      await tester.tap(find.byKey(const ValueKey('app-help-button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('page-help-sheet')), findsOneWidget);
      expect(find.text('设置怎么用'), findsOneWidget);
      expect(find.byKey(const ValueKey('help-replay-guide')), findsOneWidget);
      expect(find.byKey(const ValueKey('help-sheet-close')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('各页「?」帮助弹层', () {
    for (final page in HelpPage.values) {
      final name = helpPageTitle(page);
      testWidgets('$name：弹层标题 / 全部条目 / 重看引导 / 知道了；可关闭', (tester) async {
        final entries = pageHelpEntries[page]!;
        await pumpHelpHost(tester, page);

        expect(find.byKey(const ValueKey('page-help-sheet')), findsOneWidget);
        expect(find.text('$name怎么用'), findsOneWidget);
        final sheet = find.byKey(const ValueKey('page-help-sheet'));
        for (var i = 0; i < entries.length; i++) {
          expect(
            find.byKey(ValueKey('help-entry-${page.name}-$i')),
            findsOneWidget,
            reason: '$name 第 ${i + 1} 条',
          );
          expect(
            find.descendant(of: sheet, matching: find.text(entries[i].title)),
            findsOneWidget,
            reason: '$name: ${entries[i].title}',
          );
          expect(
            find.descendant(of: sheet, matching: find.text(entries[i].body)),
            findsOneWidget,
            reason: '$name: ${entries[i].title} 正文',
          );
        }
        expect(find.byKey(const ValueKey('help-replay-guide')), findsOneWidget);
        expect(find.byKey(const ValueKey('help-sheet-close')), findsOneWidget);
        expect(find.widgetWithText(OutlinedButton, '重看引导'), findsOneWidget);
        expect(find.widgetWithText(FilledButton, '知道了'), findsOneWidget);

        await tapVisible(tester, find.byKey(const ValueKey('help-sheet-close')));
        expect(find.byKey(const ValueKey('page-help-sheet')), findsNothing);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('弹层「重看引导」：先关弹层，再置 replay 第 1 步', (tester) async {
      await pumpHelpHost(tester, HelpPage.settings);
      await tapVisible(tester, find.byKey(const ValueKey('help-replay-guide')));

      expect(find.byKey(const ValueKey('page-help-sheet')), findsNothing);
      final container = ProviderScope.containerOf(
        tester.element(find.byKey(const ValueKey('open-page-help'))),
      );
      final session = container.read(guideControllerProvider);
      expect(session, isNotNull);
      expect(session!.stepIndex, 0);
      expect(session.replay, isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('弹层在 320×480 下可滚动、无 overflow', (tester) async {
      await pumpHelpHost(tester, HelpPage.home, size: const Size(320, 480));
      expect(find.byKey(const ValueKey('page-help-sheet')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tapVisible(tester, find.byKey(const ValueKey('help-sheet-close')));
      expect(tester.takeException(), isNull);
    });
  });
}
