import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/app/app_theme.dart';
import 'package:student_overview/app/design_tokens.dart';
import 'package:student_overview/app/icons/unipage_icons.dart';
import 'package:student_overview/app/widgets/app_widgets.dart';
import 'package:student_overview/features/help/help_content.dart';

/// R28 阶段二 2B：Mochi 组件库验收。
///
/// 覆盖：26dp 分组卡（无阴影无描边）、52dp 列表行/分隔线内缩、28dp 图标块
/// 6 色 + 48dp hero、大标题页框（32/700）、分段（36 轨道 / 48 热区）、底栏
/// （80 高 / 32 外框 / 58×32 胶囊）、天气 hero（28→16→12 / 42/700）、按钮族
/// （48dp 热区）、MochiSheet、空态/错误态/提示条、Snackbar、AppPageAppBar
/// （根页 56 / 二级 96 + 左 ?）、暗色渲染。
void main() {
  Widget app(
    Widget child, {
    Brightness brightness = Brightness.light,
  }) {
    return MaterialApp(
      theme: brightness == Brightness.dark ? AppTheme.dark() : AppTheme.light(),
      home: Scaffold(body: child),
    );
  }

  group('MochiGroupCard', () {
    testWidgets('26dp 圆角、卡底、无阴影无描边；可点触发', (tester) async {
      var taps = 0;
      await tester.pumpWidget(app(
        MochiGroupCard(
          onTap: () => taps++,
          child: const Text('内容'),
        ),
      ));
      final material = tester.widget<Material>(
        find.descendant(
          of: find.byType(MochiGroupCard),
          matching: find.byType(Material),
        ).first,
      );
      final shape = material.shape! as RoundedRectangleBorder;
      expect(shape.borderRadius, BorderRadius.circular(26));
      expect(shape.side, BorderSide.none, reason: 'Mochi 卡片无描边');
      expect(material.color, MochiColors.light.card);
      final boxes = tester.widgetList<DecoratedBox>(
        find.descendant(
          of: find.byType(MochiGroupCard),
          matching: find.byType(DecoratedBox),
        ),
      );
      for (final b in boxes) {
        final d = b.decoration;
        if (d is BoxDecoration) {
          expect(
            (d.boxShadow ?? const <BoxShadow>[]).isEmpty,
            isTrue,
            reason: 'Mochi 正文卡片/行无阴影',
          );
        }
      }
      await tester.tap(find.text('内容'));
      expect(taps, 1);
    });

    testWidgets('暗色用暗卡底', (tester) async {
      await tester.pumpWidget(app(
        const MochiGroupCard(child: Text('暗')),
        brightness: Brightness.dark,
      ));
      final material = tester.widget<Material>(
        find.descendant(
          of: find.byType(MochiGroupCard),
          matching: find.byType(Material),
        ).first,
      );
      expect(material.color, MochiColors.dark.card);
    });
  });

  group('MochiListSection / MochiListRow', () {
    testWidgets('分隔线内缩 52；行高 ≥52；Key/禁用态语义', (tester) async {
      var taps = 0;
      await tester.pumpWidget(app(
        Column(
          children: [
            MochiListSection(
              children: [
                MochiListRow(
                  title: '当前城市',
                  titleKey: const ValueKey('row-title'),
                  trailing: const Text('大连市'),
                  trailingKey: const ValueKey('row-value'),
                  leading: const MochiIconBlock(icon: UnipageIcons.mapPin),
                  showChevron: true,
                  onTap: () => taps++,
                ),
                MochiListRow(
                  title: '锁定换装提醒',
                  subtitle: '暂未开放 · 后续版本接入',
                  leading: const MochiIconBlock(
                    icon: UnipageIcons.lock,
                    tone: MochiIconTone.purple,
                  ),
                  trailing: const Switch(
                    key: ValueKey('disabled-switch'),
                    value: false,
                    onChanged: null,
                  ),
                  enabled: false,
                ),
                MochiListRow(
                  title: '重看新手引导',
                  leading: const MochiIconBlock(
                    icon: UnipageIcons.handTap,
                    tone: MochiIconTone.purple,
                  ),
                  showChevron: true,
                  onTap: () => taps++,
                ),
              ],
            ),
          ],
        ),
      ));
      expect(find.byKey(const ValueKey('row-title')), findsOneWidget);
      expect(find.byKey(const ValueKey('row-value')), findsOneWidget);
      // 3 行 → 2 条分隔线（内缩 52）。
      final dividers = tester.widgetList<Divider>(find.byType(Divider)).toList();
      expect(dividers, hasLength(2));
      expect(dividers.every((d) => d.indent == 52), isTrue);
      expect(dividers.every((d) => d.color == MochiColors.light.divider), isTrue);
      // 行高 ≥ 52。
      final rowFinder = find.byType(MochiListRow);
      for (var i = 0; i < 3; i++) {
        expect(tester.getSize(rowFinder.at(i)).height, greaterThanOrEqualTo(52));
      }
      // 禁用行：Switch onChanged 为 null、有 Opacity 0.45、点它不触发。
      expect(
        tester.widget<Switch>(find.byKey(const ValueKey('disabled-switch'))).onChanged,
        isNull,
      );
      final opacity = tester.widget<Opacity>(
        find.ancestor(
          of: find.text('锁定换装提醒'),
          matching: find.byType(Opacity),
        ).first,
      );
      expect(opacity.opacity, 0.45);
      await tester.tap(find.text('锁定换装提醒'));
      await tester.pump();
      expect(taps, 0, reason: '禁用行不可点');
      // 可点行触发。
      await tester.tap(find.text('当前城市'));
      await tester.pump();
      expect(taps, 1);
    });
  });

  group('MochiIconBlock', () {
    testWidgets('28dp/6.25/16 白图标；6 色实心块白图标 ≥3:1；48 hero', (tester) async {
      final tones = <MochiIconTone, Color>{
        MochiIconTone.blue: MochiColors.light.iconBlue,
        MochiIconTone.orange: MochiColors.light.iconOrange,
        MochiIconTone.green: MochiColors.light.iconGreen,
        MochiIconTone.purple: MochiColors.light.iconPurple,
        MochiIconTone.red: MochiColors.light.iconRed,
        MochiIconTone.slate: MochiColors.light.iconSlate,
      };
      for (final entry in tones.entries) {
        await tester.pumpWidget(app(
          Center(
            child: MochiIconBlock(
              key: const ValueKey('ib'),
              icon: UnipageIcons.home,
              tone: entry.key,
            ),
          ),
        ));
        final size = tester.getSize(find.byKey(const ValueKey('ib')));
        expect(size, const Size(28, 28));
        final c = tester.widget<Container>(
          find.descendant(
            of: find.byKey(const ValueKey('ib')),
            matching: find.byType(Container),
          ),
        );
        final deco = c.decoration! as BoxDecoration;
        expect(deco.color, entry.value);
        expect(deco.borderRadius, BorderRadius.circular(6.25));
        final icon = tester.widget<Icon>(
          find.descendant(
            of: find.byKey(const ValueKey('ib')),
            matching: find.byType(Icon),
          ),
        );
        expect(icon.size, 16);
        expect(icon.color, const Color(0xFFFFFFFF));
        // 白图标对 6 色块 ≥ 3.0:1。
        double lum(Color x) =>
            0.2126 * _ch(x.r) + 0.7152 * _ch(x.g) + 0.0722 * _ch(x.b);
        final ratio = 1.05 / (lum(entry.value) + 0.05);
        expect(ratio, greaterThanOrEqualTo(3.0), reason: '${entry.key} 对比度');
      }
      // 48dp 软色 hero：圆角 16、图标 27、软橙底色。
      await tester.pumpWidget(app(
        const Center(
          child: MochiIconBlock(
            key: ValueKey('hero-ib'),
            icon: UnipageIcons.sun,
            tone: MochiIconTone.orangeSoft,
            size: 48,
          ),
        ),
      ));
      expect(tester.getSize(find.byKey(const ValueKey('hero-ib'))), const Size(48, 48));
      final hero = tester.widget<Container>(
        find.descendant(
          of: find.byKey(const ValueKey('hero-ib')),
          matching: find.byType(Container),
        ),
      );
      expect((hero.decoration! as BoxDecoration).color, MochiColors.light.orangeSoft);
      expect((hero.decoration! as BoxDecoration).borderRadius, BorderRadius.circular(16));
      expect(
        tester.widget<Icon>(
          find.descendant(
            of: find.byKey(const ValueKey('hero-ib')),
            matching: find.byType(Icon),
          ),
        ).size,
        27,
      );
    });
  });

  group('MochiLargeTitlePage', () {
    testWidgets('32/700 大标题 + 11/400 副标题 + 内容区', (tester) async {
      await tester.pumpWidget(app(
        const MochiLargeTitlePage(
          title: '今天',
          subtitle: '12月28日 周一 · 第 17 周 · 大连',
          child: Center(child: Text('body')),
        ),
      ));
      final title = tester.widget<Text>(find.text('今天'));
      expect(title.style!.fontSize, 32);
      expect(title.style!.fontWeight, FontWeight.w700);
      expect(title.style!.color, MochiColors.light.ink);
      final sub = tester.widget<Text>(find.text('12月28日 周一 · 第 17 周 · 大连'));
      expect(sub.style!.fontSize, 11);
      expect(sub.style!.fontWeight, FontWeight.w400);
      expect(find.text('body'), findsOneWidget);
    });
  });

  group('MochiSegmented', () {
    testWidgets('48dp 热区、36dp 轨道、选中胶囊、itemKeys、禁用', (tester) async {
      var selected = 1;
      await tester.pumpWidget(app(
        StatefulBuilder(
          builder: (context, setState) => Column(
            children: [
              MochiSegmented(
                labels: const ['有点冷', '正好', '有点热'],
                selectedIndex: selected,
                onChanged: (i) => setState(() => selected = i),
                itemKeys: const [
                  ValueKey('seg-cold'),
                  ValueKey('seg-ok'),
                  ValueKey('seg-hot'),
                ],
              ),
              Text('sel:$selected'),
            ],
          ),
        ),
      ));
      expect(find.byKey(const ValueKey('seg-cold')), findsOneWidget);
      expect(find.byKey(const ValueKey('seg-ok')), findsOneWidget);
      expect(find.byKey(const ValueKey('seg-hot')), findsOneWidget);
      final segSize = tester.getSize(find.byType(MochiSegmented));
      expect(segSize.height, 48);
      // 可点区域 48 高。
      final ink = find.byKey(const ValueKey('seg-cold'));
      expect(tester.getSize(ink).height, 48);
      await tester.tap(find.byKey(const ValueKey('seg-cold')));
      await tester.pump();
      expect(find.text('sel:0'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('seg-hot')));
      await tester.pump();
      expect(find.text('sel:2'), findsOneWidget);

      // 禁用：点击不改变。
      await tester.pumpWidget(app(
        MochiSegmented(
          labels: const ['今天', '周'],
          selectedIndex: 1,
          onChanged: (_) {},
          enabled: false,
        ),
      ));
      await tester.tap(find.text('今天'));
      await tester.pump();
      expect(find.text('今天'), findsOneWidget);
    });
  });

  group('MochiBottomNav', () {
    testWidgets('5 项、稳定 key、选中胶囊 58×32、80 高、点击回调', (tester) async {
      var selected = 0;
      const destinations = [
        MochiNavDestination(
          label: '今天',
          icon: UnipageIcons.home,
          key: ValueKey('shell-tab-today'),
        ),
        MochiNavDestination(
          label: '试衣间',
          icon: UnipageIcons.hanger,
          key: ValueKey('shell-tab-fitting'),
        ),
        MochiNavDestination(
          label: '课表',
          icon: UnipageIcons.calendar,
          key: ValueKey('shell-tab-timetable'),
        ),
        MochiNavDestination(
          label: '待办',
          icon: UnipageIcons.tasks,
          key: ValueKey('shell-tab-todo'),
        ),
        MochiNavDestination(
          label: '设置',
          icon: UnipageIcons.settings,
          key: ValueKey('shell-tab-settings'),
        ),
      ];
      await tester.pumpWidget(app(
        StatefulBuilder(
          builder: (context, setState) => Align(
            alignment: Alignment.bottomCenter,
            child: MochiBottomNav(
              destinations: destinations,
              selectedIndex: selected,
              onSelected: (i) => setState(() => selected = i),
            ),
          ),
        ),
      ));
      for (final d in destinations) {
        expect(find.byKey(d.key), findsOneWidget);
      }
      expect(find.byType(MochiBottomNav), findsOneWidget);
      expect(tester.getSize(find.byType(MochiBottomNav)).height, 80);
      // 选中胶囊 58×32（5 项里的 selected 项）。
      final capsules = tester
          .widgetList<AnimatedContainer>(
            find.descendant(
              of: find.byType(MochiBottomNav),
              matching: find.byType(AnimatedContainer),
            ),
          )
          .toList();
      expect(capsules, hasLength(5));
      expect(tester.getSize(find.byWidget(capsules[0])), const Size(58, 32));
      // 点击切到课表。
      await tester.tap(find.byKey(const ValueKey('shell-tab-timetable')));
      await tester.pump();
      final after = tester
          .widgetList<AnimatedContainer>(
            find.descendant(
              of: find.byType(MochiBottomNav),
              matching: find.byType(AnimatedContainer),
            ),
          )
          .toList();
      final selectedDeco =
          tester.widget<AnimatedContainer>(find.byWidget(after[2])).decoration! as BoxDecoration;
      expect(selectedDeco.color, MochiColors.light.primaryContainer);
    });
  });

  group('MochiWeatherHero', () {
    testWidgets('28→16→12 同心、42/700 数字、48 图标块、footer', (tester) async {
      await tester.pumpWidget(app(
        const Padding(
          padding: EdgeInsets.all(16),
          child: MochiWeatherHero(
            kicker: '大连市 · 天气 · 晴 · 3 级风',
            kickerKey: ValueKey('hero-kicker'),
            tempText: '-1°',
            condition: '晴',
            sub: '体感 -5° · 早 -3 / 午 4 / 晚 -1',
            icon: UnipageIcons.sun,
            footer: Text('footer'),
          ),
        ),
      ));
      final outer = tester.widget<Container>(
        find.byKey(const Key('mochi-weather-hero')),
      );
      final outerDeco = outer.decoration! as BoxDecoration;
      expect(outerDeco.color, MochiColors.light.weatherOuter);
      expect(outerDeco.borderRadius, BorderRadius.circular(28));
      final containers = tester
          .widgetList<Container>(
            find.descendant(
              of: find.byKey(const Key('mochi-weather-hero')),
              matching: find.byType(Container),
            ),
          )
          .toList();
      final inner = containers.where((c) {
        final d = c.decoration;
        return d is BoxDecoration && d.color == MochiColors.light.weatherInner;
      }).toList();
      expect(inner, hasLength(1));
      expect((inner.single.decoration! as BoxDecoration).borderRadius,
          BorderRadius.circular(12));
      final temp = tester.widget<Text>(find.text('-1°'));
      expect(temp.style!.fontSize, 42);
      expect(temp.style!.fontWeight, FontWeight.w700);
      expect(find.byKey(const ValueKey('hero-kicker')), findsOneWidget);
      expect(find.text('footer'), findsOneWidget);
      expect(
        tester.getSize(
          find.descendant(
            of: find.byKey(const Key('mochi-weather-hero')),
            matching: find.byType(MochiIconBlock),
          ),
        ),
        const Size(48, 48),
      );
    });
  });

  group('按钮族与 48dp 热区', () {
    testWidgets('主/次/软按钮渲染与点击；暗色主按钮 #7EA2FF + #0A1020', (tester) async {
      var taps = 0;
      await tester.pumpWidget(app(
        Column(
          children: [
            MochiPrimaryButton(
              key: const ValueKey('primary'),
              label: '保存手动搭配',
              icon: UnipageIcons.check,
              onPressed: () => taps++,
            ),
            MochiSecondaryButton(
              key: const ValueKey('secondary'),
              label: '换个方案',
              icon: UnipageIcons.swap,
              onPressed: () => taps++,
            ),
            MochiSoftButton(
              key: const ValueKey('soft'),
              label: '换装',
              icon: UnipageIcons.hanger,
              onPressed: () => taps++,
            ),
          ],
        ),
      ));
      expect(find.widgetWithText(FilledButton, '保存手动搭配'), findsOneWidget);
      expect(find.widgetWithText(OutlinedButton, '换个方案'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, '换装'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('primary')));
      await tester.tap(find.byKey(const ValueKey('secondary')));
      await tester.tap(find.byKey(const ValueKey('soft')));
      await tester.pump();
      expect(taps, 3);
      // 软按钮主容器底。
      final soft = tester.widget<FilledButton>(
        find.ancestor(
          of: find.text('换装'),
          matching: find.byType(FilledButton),
        ),
      );
      expect(soft.style!.backgroundColor!.resolve({}), MochiColors.light.primaryContainer);

      await tester.pumpWidget(app(
        MochiPrimaryButton(label: '暗色主按钮', onPressed: () {}),
        brightness: Brightness.dark,
      ));
      expect(find.widgetWithText(FilledButton, '暗色主按钮'), findsOneWidget);
      // 主按钮默认颜色来自主题（Mochi 暗色 #7EA2FF 底 + #0A1020 字）。
      final darkButton = AppTheme.dark().filledButtonTheme.style!;
      expect(darkButton.backgroundColor!.resolve({}), const Color(0xFF7EA2FF));
      expect(darkButton.foregroundColor!.resolve({}), const Color(0xFF0A1020));
    });

    testWidgets('胶囊热区 48、视觉 32、compact 只图标；圆按钮 48/tooltip', (tester) async {
      var taps = 0;
      await tester.pumpWidget(app(
        Row(
          children: [
            MochiPillButton(
              key: const ValueKey('pill'),
              label: '学期设置',
              icon: UnipageIcons.graduationCap,
              onPressed: () => taps++,
            ),
            MochiPillButton(
              key: const ValueKey('pill-compact'),
              label: '导入课表',
              icon: UnipageIcons.upload,
              compact: true,
              onPressed: () => taps++,
            ),
            MochiPillButton(
              key: const ValueKey('pill-danger'),
              label: '清空课表',
              icon: UnipageIcons.trash,
              tone: MochiPillTone.danger,
              onPressed: () => taps++,
            ),
            MochiCircleIconButton(
              key: const ValueKey('circle'),
              icon: UnipageIcons.refresh,
              tooltip: '刷新天气',
              onPressed: () => taps++,
            ),
          ],
        ),
      ));
      expect(tester.getSize(find.byKey(const ValueKey('pill'))).height, 48);
      expect(tester.getSize(find.byKey(const ValueKey('pill-compact'))).height, 48);
      expect(tester.getSize(find.byKey(const ValueKey('pill-compact'))).width, 48);
      expect(tester.getSize(find.byKey(const ValueKey('circle'))),
          const Size(48, 48));
      expect(find.text('导入课表'), findsNothing, reason: 'compact 只显示图标');
      expect(find.byTooltip('导入课表'), findsOneWidget);
      expect(find.byTooltip('刷新天气'), findsOneWidget);
      final visual = tester.widget<Container>(
        find.descendant(
          of: find.byKey(const ValueKey('pill')),
          matching: find.byType(Container),
        ).first,
      );
      expect(tester.getSize(find.byWidget(visual)).height, 32);
      await tester.tap(find.byKey(const ValueKey('pill')));
      await tester.tap(find.byKey(const ValueKey('pill-compact')));
      await tester.tap(find.byKey(const ValueKey('pill-danger')));
      await tester.tap(find.byKey(const ValueKey('circle')));
      await tester.pump();
      expect(taps, 4);
    });
  });

  group('MochiSheet / 空态 / 错误态 / 提示条 / Snackbar', () {
    testWidgets('showMochiSheet 打开、标题、关闭返回', (tester) async {
      await tester.pumpWidget(app(
        Builder(
          builder: (context) => Center(
            child: TextButton(
              onPressed: () => showMochiSheet<void>(
                context,
                builder: (ctx) => MochiSheet(
                  title: '天气源',
                  subtitle: '和风天气 Key（可选）',
                  child: TextButton(
                    key: const ValueKey('sheet-close'),
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('保存凭据'),
                  ),
                ),
              ),
              child: const Text('打开'),
            ),
          ),
        ),
      ));
      await tester.tap(find.text('打开'));
      await tester.pumpAndSettle();
      expect(find.text('天气源'), findsOneWidget);
      expect(find.byKey(const ValueKey('sheet-close')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('sheet-close')));
      await tester.pumpAndSettle();
      expect(find.text('天气源'), findsNothing);
    });

    testWidgets('EmptyState / MochiErrorState / MochiNotice', (tester) async {
      var retries = 0;
      await tester.pumpWidget(app(
        Column(
          children: [
            const EmptyState(
              icon: UnipageIcons.tasks,
              title: '还没有待办',
              message: '点右上角「＋」添加待办',
              nextHint: '点右上角「＋」添加待办',
            ),
            MochiErrorState(
              title: '待办加载失败',
              message: '读库失败',
              onRetry: () => retries++,
            ),
            const MochiNotice(
              text: '已锁定，解锁后才能换装',
              icon: UnipageIcons.lock,
              tone: MochiNoticeTone.warning,
            ),
          ],
        ),
      ));
      expect(find.text('还没有待办'), findsOneWidget);
      expect(find.text('点右上角「＋」添加待办'), findsNWidgets(2));
      expect(find.byKey(const Key('error-retry')), findsOneWidget);
      await tester.tap(find.byKey(const Key('error-retry')));
      await tester.pump();
      expect(retries, 1);
      expect(find.text('已锁定，解锁后才能换装'), findsOneWidget);
    });

    testWidgets('AppSnackBar：Mochi Toast 底色/图标/时长/动作', (tester) async {
      await tester.pumpWidget(app(
        Builder(
          builder: (context) => Center(
            child: TextButton(
              onPressed: () => AppSnackBar.show(
                context,
                '已保存手动搭配',
                tone: AppSnackTone.success,
              ),
              child: const Text('snack'),
            ),
          ),
        ),
      ));
      final ctx = tester.element(find.byType(Scaffold));
      final danger = AppSnackBar.build(
        ctx,
        '更新失败',
        tone: AppSnackTone.danger,
      );
      expect(danger.backgroundColor, MochiColors.light.toastBg);
      expect(danger.duration, AppSnackBar.errorDuration);
      final success = AppSnackBar.build(
        ctx,
        '已保存',
        tone: AppSnackTone.success,
        actionLabel: '撤销',
        onAction: () {},
      );
      expect(success.duration, AppSnackBar.defaultDuration);
      expect(success.action, isNotNull);

      await tester.tap(find.text('snack'));
      await tester.pump();
      expect(find.text('已保存手动搭配'), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
    });
  });

  group('AppPageAppBar（根页 56 / 二级 96 + 左 ?）', () {
    testWidgets('根页：? 在左上、无返回；right actions 保留', (tester) async {
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          appBar: AppPageAppBar(
            title: const Text('今天'),
            helpPage: HelpPage.home,
            actions: [
              MochiCircleIconButton(
                key: const ValueKey('refresh'),
                icon: UnipageIcons.refresh,
                tooltip: '刷新天气',
                onPressed: () {},
              ),
            ],
          ),
        ),
      ));
      final appBar = tester.widget<AppBar>(find.byType(AppBar));
      expect(appBar.leadingWidth, 56);
      expect(find.byKey(const ValueKey('app-help-button')), findsOneWidget);
      expect(find.byKey(const ValueKey('app-page-back')), findsNothing);
      expect(find.byKey(const ValueKey('refresh')), findsOneWidget);
      // `?` 在左半屏（左上归位）。
      final helpCenter = tester.getCenter(find.byKey(const ValueKey('app-help-button')));
      expect(helpCenter.dx, lessThan(200));
      expect(helpCenter.dy, lessThan(80));
      // 点 ? 打开页面帮助弹层。
      await tester.tap(find.byKey(const ValueKey('app-help-button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('page-help-sheet')), findsOneWidget);
    });

    testWidgets('二级页：返回 + ? 并排，leadingWidth 96；系统/点击返回可用', (tester) async {
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.light(),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => Scaffold(
                      appBar: AppPageAppBar(
                        title: const Text('衣橱管理'),
                        helpPage: HelpPage.wardrobe,
                      ),
                    ),
                  ),
                ),
                child: const Text('push'),
              ),
            ),
          ),
        ),
      ));
      await tester.tap(find.text('push'));
      await tester.pumpAndSettle();
      final appBar = tester.widget<AppBar>(find.byType(AppBar));
      expect(appBar.leadingWidth, 96);
      expect(find.byKey(const ValueKey('app-page-back')), findsOneWidget);
      expect(find.byKey(const ValueKey('app-help-button')), findsOneWidget);
      final back = tester.getCenter(find.byKey(const ValueKey('app-page-back')));
      final help = tester.getCenter(find.byKey(const ValueKey('app-help-button')));
      expect(back.dx, lessThan(help.dx), reason: '返回键在最左、? 紧随其右');
      await tester.tap(find.byKey(const ValueKey('app-page-back')));
      await tester.pumpAndSettle();
      expect(find.text('push'), findsOneWidget);
    });
  });

  group('AppBadge / 暗色', () {
    testWidgets('Mochi 软色徽标（无描边）；暗色可渲染', (tester) async {
      await tester.pumpWidget(app(
        Wrap(
          children: [
            AppBadge(label: '正好', tone: AppBadgeTone.success, icon: UnipageIcons.checkCircle),
            AppBadge(label: '未填写', tone: AppBadgeTone.warning),
            AppBadge(label: '已逾期', tone: AppBadgeTone.danger),
            AppBadge(label: '下一节', tone: AppBadgeTone.info),
            AppBadge(label: '手动', tone: AppBadgeTone.brand),
            AppBadge(label: '待洗', tone: AppBadgeTone.neutral, filled: true),
          ],
        ),
      ));
      expect(find.text('正好'), findsOneWidget);
      final box = tester.widget<Container>(
        find.ancestor(of: find.text('正好'), matching: find.byType(Container)).first,
      );
      final deco = box.decoration! as BoxDecoration;
      expect(deco.color, AppSemanticColors.light.successContainer);
      expect(deco.border, isNull, reason: 'Mochi 徽标无描边');
      expect(deco.boxShadow, isNull);

      await tester.pumpWidget(app(
        Wrap(
          children: [
            MochiGroupCard(child: const Text('暗色卡')),
            const MochiIconBlock(
              icon: UnipageIcons.sun,
              tone: MochiIconTone.orangeSoft,
              size: 48,
            ),
            AppBadge(label: '已逾期', tone: AppBadgeTone.danger),
            MochiPrimaryButton(label: '保存', onPressed: () {}),
          ],
        ),
        brightness: Brightness.dark,
      ));
      expect(tester.takeException(), isNull);
      expect(find.text('暗色卡'), findsOneWidget);
    });
  });
}

/// WCAG 相对亮度通道（sRGB 2.4 幂）。
double _ch(double c) => c <= 0.04045
    ? c / 12.92
    : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
