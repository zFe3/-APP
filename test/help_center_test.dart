import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/features/guide/guide_content.dart';
import 'package:student_overview/features/guide/guide_controller.dart';
import 'package:student_overview/features/help/help_center_page.dart';
import 'package:student_overview/features/help/help_content.dart';

import 'guide_test_support.dart';

/// R21 W3：帮助中心（使用帮助）UI + 帮助数据校验。
///
/// 契约：
/// - 帮助中心：AppBar「使用帮助」、root key、顶部「第一次用？」+ 重看引导、
///   8 类主题标题逐字在、常见问题 ≥4；不出现版本号；
/// - 数据：7 页帮助 3–6 条、帮助中心 8 类（标题固定）、FAQ ≥4、无开发术语、
///   正文长度合理；全部离线静态文案。
void main() {
  const topicTitles = <String>[
    '天气与穿搭',
    '衣柜',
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
    '锁定后拖进脏衣篓为什么只标「待洗」？',
    '为什么提醒会晚几分钟？',
    '不填和风 Key 也能用吗？',
  ];

  Future<void> pumpHelpCenter(WidgetTester tester) async {
    tester.view.physicalSize = const Size(420, 950);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: HelpCenterPage())),
    );
    await tester.pumpAndSettle();
  }

  Future<void> scrollTo(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(
      finder,
      240,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
  }

  group('帮助数据（离线静态）', () {
    test('pageHelpEntries：7 页齐全、每页 3–6 条、标题/正文非空且长度合理', () {
      expect(HelpPage.values, hasLength(7));
      expect(helpPageTitle(HelpPage.home), '首页');
      expect(helpPageTitle(HelpPage.timetable), '课表');
      expect(helpPageTitle(HelpPage.todo), '待办');
      expect(helpPageTitle(HelpPage.focus), '专注');
      expect(helpPageTitle(HelpPage.wardrobe), '衣柜');
      expect(helpPageTitle(HelpPage.laundry), '脏衣篓');
      expect(helpPageTitle(HelpPage.settings), '设置');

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
          expect(titles.add(e.title), isTrue, reason: '${page.name} 条目标题重复：${e.title}');
        }
      }
    });

    test('helpCenterTopics：8 类、标题固定、每类 2–4 条、FAQ ≥4 且含指定问题', () {
      expect(helpCenterTopics, hasLength(8));
      expect(
        helpCenterTopics.map((t) => t.title).toList(),
        topicTitles,
        reason: '8 类主题标题与顺序固定',
      );
      // 前 7 类（功能目录）每类 2–4 条；最后一类「常见问题」单独要求 ≥4 条。
      for (final topic in helpCenterTopics.take(7)) {
        expect(
          topic.entries.length,
          inInclusiveRange(2, 4),
          reason: '${topic.title} 每类 2–4 条',
        );
        for (final e in topic.entries) {
          expect(e.title.trim(), isNotEmpty, reason: '${topic.title} 有空标题');
          expect(e.body.trim(), isNotEmpty, reason: '${topic.title}/${e.title} 空正文');
        }
      }
      final faq = helpCenterTopics.last;
      expect(faq.title, '常见问题');
      expect(faq.entries.length, greaterThanOrEqualTo(4));
      expect(
        faq.entries.map((e) => e.title).toSet(),
        containsAll(faqQuestions),
      );
    });

    test('全部帮助文案：用户语言，不含开发术语', () {
      const forbidden = [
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
      final allEntries = <HelpEntry>[
        for (final page in HelpPage.values) ...pageHelpEntries[page]!,
        for (final topic in helpCenterTopics) ...topic.entries,
      ];
      expect(allEntries, isNotEmpty);
      for (final e in allEntries) {
        final text = '${e.title}\n${e.body}'.toLowerCase();
        for (final word in forbidden) {
          expect(
            text.contains(word),
            isFalse,
            reason: '「${e.title}」出现开发术语「$word」',
          );
        }
      }
      // 帮助中心标题本身也不带开发术语/版本号。
      for (final topic in helpCenterTopics) {
        expect(topic.title, isNot(contains('版本')));
      }
    });
  });

  group('帮助中心页面', () {
    testWidgets('标题「使用帮助」+ root key + 第一次用？+ 8 类主题逐字在 + 常见问题 ≥4；无版本号', (
      tester,
    ) async {
      await pumpHelpCenter(tester);

      expect(find.byKey(const ValueKey('help-center-page')), findsOneWidget);
      expect(find.text('使用帮助'), findsOneWidget);
      expect(find.text('第一次用？'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('help-center-replay-guide')),
        findsOneWidget,
      );

      // 逐类滚过去：卡片可见 + 标题逐字在。
      for (var i = 0; i < topicTitles.length; i++) {
        final card = find.byKey(ValueKey('help-topic-$i'));
        await scrollTo(tester, card);
        expect(card, findsOneWidget, reason: '缺少主题卡：${topicTitles[i]}');
        expect(find.text(topicTitles[i]), findsOneWidget);
        expect(tester.takeException(), isNull);
      }

      // 常见问题：5 条问答在，问题逐字在。
      final faqEntryKeys = find.byWidgetPredicate(
        (w) =>
            w.key is ValueKey<String> &&
            (w.key! as ValueKey<String>).value.startsWith(
              'help-topic-7-entry-',
            ),
      );
      expect(faqEntryKeys, findsNWidgets(faqQuestions.length));
      for (final q in faqQuestions) {
        expect(find.text(q), findsOneWidget, reason: '常见问题缺：$q');
      }

      // 不出现版本号（版本号不面向用户）。
      expect(find.textContaining('0.4'), findsNothing);
      expect(find.textContaining('版本'), findsNothing);
    });

    testWidgets('点「重看引导」→ 引导会话为 replay 第 1 步（无宿主时只验状态）', (tester) async {
      await pumpHelpCenter(tester);

      final replay = find.byKey(const ValueKey('help-center-replay-guide'));
      expect(replay.hitTestable(), findsOneWidget);
      await tester.tap(replay);
      await tester.pumpAndSettle();

      final container = ProviderScope.containerOf(
        tester.element(find.byType(HelpCenterPage)),
      );
      final session = container.read(guideControllerProvider);
      expect(session, isNotNull);
      expect(session!.stepIndex, 0);
      expect(session.replay, isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      '全流程：首页设置 → 使用帮助 → 重看引导 → 引导宿主回首页并弹第 1 步',
      (tester) async {
        final db = newGuideDb();
        addTearDown(db.close);
        await seedOldUser(db);
        await pumpGuideApp(tester, db: db);
        expect(find.byKey(const Key('quick-start-guide')), findsNothing);

        // 首页右上角「设置」→ 设置页「帮助」组 → 使用帮助。
        await openSettingsFromHome(tester);
        final entry = find.byKey(const ValueKey('settings-help-center'));
        expect(entry, findsOneWidget, reason: '设置页应有「使用帮助」入口');
        await tester.ensureVisible(entry);
        await tester.pumpAndSettle();
        await tester.tap(entry);
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('help-center-page')), findsOneWidget);

        // 帮助中心顶部「重看引导」：宿主负责回首页并弹第 1 步。
        final replay = find.byKey(const ValueKey('help-center-replay-guide'));
        expect(replay.hitTestable(), findsOneWidget);
        await tester.tap(replay);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('help-center-page')),
          findsNothing,
          reason: '重看引导后应离开帮助中心、回首页',
        );
        expect(find.byKey(const Key('quick-start-guide')), findsOneWidget);
        expect(find.text(kGuideSteps.first.title), findsOneWidget);
        expect(find.text(guideProgressLabel(0)), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
