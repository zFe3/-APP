import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/app/app_theme.dart';
import 'package:student_overview/app/design_tokens.dart';
import 'package:student_overview/app/widgets/app_widgets.dart';
import 'package:student_overview/app/icons/unipage_icons.dart';

/// R20 W2：通用组件（AppCard / SectionHeader / EmptyState / AppBadge /
/// AppSnackBar / showAppBottomSheet）的渲染、交互、主题与减弱动效验收。
void main() {
  void usePhoneSize(WidgetTester tester) {
    tester.view.physicalSize = const Size(420, 950);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Widget buildApp(Widget home, {bool dark = false, bool reduceMotion = false}) {
    return MaterialApp(
      theme: dark ? AppTheme.dark() : AppTheme.light(),
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      builder: reduceMotion
          ? (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: true),
              child: child ?? const SizedBox.shrink(),
            )
          : null,
      home: home,
    );
  }

  Future<void> pumpApp(
    WidgetTester tester,
    Widget home, {
    bool dark = false,
    bool reduceMotion = false,
  }) async {
    usePhoneSize(tester);
    await tester.pumpWidget(
      buildApp(home, dark: dark, reduceMotion: reduceMotion),
    );
  }

  Widget page(Widget child) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.page),
          child: child,
        ),
      ),
    );
  }

  /// AppCard 外层的轻阴影 DecoratedBox（inset/暗色下应不存在）。
  Finder shadowBoxIn(Key cardKey) {
    return find.descendant(
      of: find.byKey(cardKey),
      matching: find.byWidgetPredicate((widget) {
        if (widget is! DecoratedBox) return false;
        final decoration = widget.decoration;
        return decoration is BoxDecoration &&
            (decoration.boxShadow?.isNotEmpty ?? false);
      }),
    );
  }

  Material cardMaterial(WidgetTester tester, Key cardKey) {
    return tester.widget<Material>(
      find
          .descendant(of: find.byKey(cardKey), matching: find.byType(Material))
          .first,
    );
  }

  /// EmptyState 的软色圆角图标块（Mochi：默认 56/圆角 16、compact 44/圆角 12；
  /// 不再是旧的圆形太阳底）。
  Finder iconBlockIn(Key emptyKey) {
    return find.descendant(
      of: find.byKey(emptyKey),
      matching: find.byWidgetPredicate((widget) {
        if (widget is! Container) return false;
        final decoration = widget.decoration;
        return decoration is BoxDecoration &&
            decoration.color != null &&
            decoration.borderRadius != null;
      }),
    );
  }

  BoxDecoration badgeDecoration(WidgetTester tester, Key badgeKey) {
    final container = tester.widget<Container>(
      find
          .descendant(
            of: find.byKey(badgeKey),
            matching: find.byType(Container),
          )
          .first,
    );
    return container.decoration! as BoxDecoration;
  }

  Text badgeText(WidgetTester tester, Key badgeKey) {
    return tester.widget<Text>(
      find
          .descendant(of: find.byKey(badgeKey), matching: find.byType(Text))
          .first,
    );
  }

  /// 结束 SnackBar 测试前卸载整棵树：ScaffoldMessenger.dispose 会取消 3s 停留
  /// 定时器，避免「A Timer is still pending」。
  Future<void> disposeSnackBars(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  }

  Widget snackPage({
    required String message,
    AppSnackTone tone = AppSnackTone.neutral,
    String? actionLabel,
    VoidCallback? onAction,
    Duration? duration,
  }) {
    return Scaffold(
      body: Builder(
        builder: (context) {
          return Center(
            child: FilledButton(
              key: const Key('show-snack'),
              onPressed: () => AppSnackBar.show(
                context,
                message,
                tone: tone,
                actionLabel: actionLabel,
                onAction: onAction,
                duration: duration,
              ),
              child: const Text('显示提示'),
            ),
          );
        },
      ),
    );
  }

  group('AppCard', () {
    testWidgets('渲染 child，key 落在卡片本身且可定位', (tester) async {
      await pumpApp(
        tester,
        page(const AppCard(key: Key('card'), child: Text('卡片内容'))),
      );

      expect(find.byKey(const Key('card')), findsOneWidget);
      expect(
        tester.widget<AppCard>(find.byKey(const Key('card'))),
        isA<AppCard>(),
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('card')),
          matching: find.text('卡片内容'),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('onTap 触发', (tester) async {
      var taps = 0;
      await pumpApp(
        tester,
        page(
          AppCard(
            key: const Key('tap-card'),
            onTap: () => taps++,
            child: const Text('点我'),
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('tap-card')));
      await tester.pumpAndSettle();
      expect(taps, 1);
      expect(tester.takeException(), isNull);
    });

    testWidgets('raised：亮色卡底 + 26dp 圆角 + 无描边 + 无阴影', (tester) async {
      await pumpApp(
        tester,
        page(const AppCard(key: Key('raised-card'), child: Text('纸面'))),
      );

      final material = cardMaterial(tester, const Key('raised-card'));
      expect(material.color, AppColors.lightCard);
      expect(material.color, const Color(0xFFFFFFFF));
      final shape = material.shape! as RoundedRectangleBorder;
      expect(shape.borderRadius, AppRadius.cardAll);
      expect(shape.borderRadius, const BorderRadius.all(Radius.circular(26)));
      // Mochi：正文卡片无描边、无阴影（阴影只给底栏/浮层/FAB/菜单/Toast/开关）。
      expect(shape.side, BorderSide.none);
      expect(shadowBoxIn(const Key('raised-card')), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('inset：card2 底、16dp 圆角、无描边、无阴影', (tester) async {
      await pumpApp(
        tester,
        page(
          const AppCard(
            key: Key('inset-card'),
            tone: AppCardTone.inset,
            child: Text('太阳底'),
          ),
        ),
      );

      final material = cardMaterial(tester, const Key('inset-card'));
      expect(material.color, AppColors.lightCard2);
      expect(material.color, const Color(0xFFF7F8FB));
      final shape = material.shape! as RoundedRectangleBorder;
      expect(shape.borderRadius, const BorderRadius.all(Radius.circular(16)));
      expect(shape.side, BorderSide.none);
      expect(shadowBoxIn(const Key('inset-card')), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('暗色主题：raised 用暗卡、inset 用暗 card2，无描边无阴影不抛错', (tester) async {
      await pumpApp(
        tester,
        page(
          const Column(
            children: [
              AppCard(key: Key('dark-raised'), child: Text('暗色纸面')),
              SizedBox(height: AppSpacing.md),
              AppCard(
                key: Key('dark-inset'),
                tone: AppCardTone.inset,
                child: Text('暗色太阳底'),
              ),
            ],
          ),
        ),
        dark: true,
      );

      final raised = cardMaterial(tester, const Key('dark-raised'));
      expect(raised.color, AppColors.darkCard);
      final shape = raised.shape! as RoundedRectangleBorder;
      expect(shape.borderRadius, AppRadius.cardAll);
      expect(shape.side, BorderSide.none);
      expect(shadowBoxIn(const Key('dark-raised')), findsNothing);

      final inset = cardMaterial(tester, const Key('dark-inset'));
      expect(inset.color, AppColors.darkCard2);
      expect(inset.color, const Color(0xFF2C2C2E));
      final insetShape = inset.shape! as RoundedRectangleBorder;
      expect(insetShape.borderRadius, const BorderRadius.all(Radius.circular(16)));
      expect(insetShape.side, BorderSide.none);
      expect(shadowBoxIn(const Key('dark-inset')), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('卡片内按钮可点、不被吞掉；点空白处才触发卡片 onTap', (tester) async {
      var cardTaps = 0;
      var buttonTaps = 0;
      await pumpApp(
        tester,
        page(
          SizedBox(
            width: 320,
            child: AppCard(
              key: const Key('nested-card'),
              onTap: () => cardTaps++,
              child: Align(
                alignment: Alignment.centerLeft,
                child: FilledButton(
                  key: const Key('nested-button'),
                  onPressed: () => buttonTaps++,
                  child: const Text('保存'),
                ),
              ),
            ),
          ),
        ),
      );

      // 点按钮：按钮回调触发；内层按钮赢得手势竞争，卡片不重复触发。
      await tester.tap(find.byKey(const Key('nested-button')));
      await tester.pumpAndSettle();
      expect(buttonTaps, 1);
      expect(cardTaps, 0);

      // 点卡片内边距空白处：整卡 onTap 正常触发。
      final topLeft = tester.getTopLeft(find.byKey(const Key('nested-card')));
      await tester.tapAt(topLeft + const Offset(8, 8));
      await tester.pumpAndSettle();
      expect(cardTaps, 1);
      expect(buttonTaps, 1);
      expect(tester.takeException(), isNull);
    });
  });

  group('SectionHeader', () {
    testWidgets('title / subtitle / leading / trailing 全部渲染，trailing 可点', (
      tester,
    ) async {
      var taps = 0;
      await pumpApp(
        tester,
        page(
          SectionHeader(
            key: const Key('section-header'),
            leading: const Icon(
              Icons.auto_awesome,
              key: Key('section-leading'),
            ),
            title: '今日推荐',
            subtitle: '按天气与课表挑一套',
            trailing: TextButton(
              key: const Key('section-trailing'),
              onPressed: () => taps++,
              child: const Text('换一套'),
            ),
          ),
        ),
      );

      expect(find.byKey(const Key('section-header')), findsOneWidget);
      expect(find.byKey(const Key('section-leading')), findsOneWidget);
      expect(find.byIcon(Icons.auto_awesome), findsOneWidget);
      expect(find.text('今日推荐'), findsOneWidget);
      expect(find.text('按天气与课表挑一套'), findsOneWidget);
      expect(find.byKey(const Key('section-trailing')), findsOneWidget);

      final title = tester.widget<Text>(find.text('今日推荐'));
      // Mochi 分区标题：13.5/600，正文色。
      expect(title.style?.fontWeight, FontWeight.w600);
      expect(title.style?.fontSize, 13.5);
      expect(title.style?.color, AppColors.lightOn);
      final subtitle = tester.widget<Text>(find.text('按天气与课表挑一套'));
      // Mochi 副文：11/400，次文色。
      expect(subtitle.style?.fontSize, 11);
      expect(subtitle.style?.fontWeight, FontWeight.w400);
      expect(subtitle.style?.color, AppColors.lightOnVariant);

      await tester.tap(find.byKey(const Key('section-trailing')));
      await tester.pumpAndSettle();
      expect(taps, 1);
      expect(tester.takeException(), isNull);
    });

    testWidgets('无 subtitle 时不渲染副标题；空串同样不渲染', (tester) async {
      List<String?> sectionTexts() {
        return tester
            .widgetList<Text>(
              find.descendant(
                of: find.byType(SectionHeader),
                matching: find.byType(Text),
              ),
            )
            .map((text) => text.data)
            .toList();
      }

      await pumpApp(tester, page(const SectionHeader(title: '仅标题')));
      expect(find.byType(SectionHeader), findsOneWidget);
      expect(sectionTexts(), ['仅标题']);

      await pumpApp(
        tester,
        page(const SectionHeader(title: '仅标题', subtitle: '')),
      );
      expect(sectionTexts(), ['仅标题']);
      expect(tester.takeException(), isNull);
    });
  });

  group('EmptyState', () {
    testWidgets(
      'icon + title + message 渲染；actionLabel + onAction 按钮出现并触发；key 可定位',
      (tester) async {
        var taps = 0;
        await pumpApp(
          tester,
          page(
            EmptyState(
              key: const Key('empty-state'),
              icon: Icons.inbox_outlined,
              title: '还没有待办',
              message: '点右下角加一个，或从课表生成',
              actionLabel: '新建待办',
              actionKey: const Key('empty-action'),
              onAction: () => taps++,
            ),
          ),
        );

        expect(find.byKey(const Key('empty-state')), findsOneWidget);
        expect(find.byIcon(Icons.inbox_outlined), findsOneWidget);
        expect(find.text('还没有待办'), findsOneWidget);
        expect(find.text('点右下角加一个，或从课表生成'), findsOneWidget);
        // Mochi：空态说明正文 11/400、次文色。
        final message = tester.widget<Text>(
          find.text('点右下角加一个，或从课表生成'),
        );
        expect(message.style?.fontSize, 11);
        expect(message.style?.fontWeight, FontWeight.w400);
        expect(message.style?.color, AppColors.lightOnVariant);
        expect(find.byType(OutlinedButton), findsOneWidget);
        expect(find.widgetWithText(OutlinedButton, '新建待办'), findsOneWidget);
        expect(find.byKey(const Key('empty-action')), findsOneWidget);
        expect(find.byIcon(Icons.add), findsNothing);

        await tester.tap(find.byKey(const Key('empty-action')));
        await tester.pumpAndSettle();
        expect(taps, 1);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('compact + actionIcon：软色图标块 44、图标 22，动作带 16px 图标', (
      tester,
    ) async {
      var taps = 0;
      await pumpApp(
        tester,
        page(
          EmptyState(
            key: const Key('empty-compact'),
            icon: Icons.menu_book_outlined,
            title: '暂无课表',
            actionLabel: '导入课表',
            actionIcon: Icons.upload_file,
            actionKey: const Key('empty-action-icon'),
            onAction: () => taps++,
            compact: true,
          ),
        ),
      );

      expect(find.text('暂无课表'), findsOneWidget);
      expect(find.byIcon(Icons.menu_book_outlined), findsOneWidget);
      expect(find.byIcon(Icons.upload_file), findsOneWidget);
      expect(find.widgetWithText(OutlinedButton, '导入课表'), findsOneWidget);

      // Mochi compact：44dp 软色圆角块（card2、圆角 12）+ 22px 图标。
      final iconBox = iconBlockIn(const Key('empty-compact'));
      expect(iconBox, findsOneWidget);
      expect(tester.getSize(iconBox), const Size(44, 44));
      final boxDecoration =
          tester.widget<Container>(iconBox).decoration! as BoxDecoration;
      expect(boxDecoration.color, AppColors.lightCard2);
      expect(boxDecoration.borderRadius, BorderRadius.circular(12));
      expect(
        tester.widget<Icon>(find.byIcon(Icons.menu_book_outlined)).size,
        22,
      );
      // Mochi 动作图标 16（旧版 18）。
      expect(tester.widget<Icon>(find.byIcon(Icons.upload_file)).size, 16);

      await tester.tap(find.byKey(const Key('empty-action-icon')));
      await tester.pumpAndSettle();
      expect(taps, 1);
      expect(tester.takeException(), isNull);
    });

    testWidgets('无 message / action 时不报错；默认图标块 56；缺 onAction 不渲染按钮', (
      tester,
    ) async {
      await pumpApp(
        tester,
        page(
          const EmptyState(
            key: Key('empty-plain'),
            icon: Icons.event_busy_outlined,
            title: '今天没有安排',
          ),
        ),
      );

      expect(find.text('今天没有安排'), findsOneWidget);
      expect(find.byIcon(Icons.event_busy_outlined), findsOneWidget);
      expect(find.byType(OutlinedButton), findsNothing);
      expect(
        find.descendant(
          of: find.byType(EmptyState),
          matching: find.byType(Text),
        ),
        findsOneWidget,
      );
      // Mochi 默认：56dp 软色圆角块（primaryContainer、圆角 16）+ 26px 图标。
      final iconBox = iconBlockIn(const Key('empty-plain'));
      expect(iconBox, findsOneWidget);
      expect(tester.getSize(iconBox), const Size(56, 56));
      final boxDecoration =
          tester.widget<Container>(iconBox).decoration! as BoxDecoration;
      expect(boxDecoration.color, AppColors.lightPrimaryContainer);
      expect(boxDecoration.borderRadius, BorderRadius.circular(16));
      expect(
        tester.widget<Icon>(find.byIcon(Icons.event_busy_outlined)).size,
        26,
      );
      expect(tester.takeException(), isNull);

      // 空白 message 不渲染；只有 actionLabel 没有 onAction 时不渲染按钮。
      await pumpApp(
        tester,
        page(
          const EmptyState(
            icon: Icons.event_busy_outlined,
            title: '今天没有安排',
            message: '   ',
            actionLabel: '去添加',
          ),
        ),
      );
      expect(
        find.descendant(
          of: find.byType(EmptyState),
          matching: find.byType(Text),
        ),
        findsOneWidget,
      );
      expect(find.byType(OutlinedButton), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('多动作 actions：按顺序渲染并可分别触发；给了 actions 就不再渲染 actionLabel 回退', (
      tester,
    ) async {
      var primaryTaps = 0;
      var secondaryTaps = 0;
      var textTaps = 0;
      var fallbackTaps = 0;
      await pumpApp(
        tester,
        page(
          EmptyState(
            key: const Key('empty-actions'),
            icon: Icons.inbox_outlined,
            title: '还没有内容',
            message: '可以从课表导入，或手动新建',
            actionLabel: '回退动作',
            onAction: () => fallbackTaps++,
            actions: [
              FilledButton(
                key: const Key('empty-actions-primary'),
                onPressed: () => primaryTaps++,
                child: const Text('从课表导入'),
              ),
              OutlinedButton(
                key: const Key('empty-actions-secondary'),
                onPressed: () => secondaryTaps++,
                child: const Text('手动新建'),
              ),
              TextButton(
                key: const Key('empty-actions-tertiary'),
                onPressed: () => textTaps++,
                child: const Text('稍后再说'),
              ),
            ],
          ),
        ),
      );

      expect(find.byKey(const Key('empty-actions')), findsOneWidget);
      expect(find.byKey(const Key('empty-actions-primary')), findsOneWidget);
      expect(find.byKey(const Key('empty-actions-secondary')), findsOneWidget);
      expect(find.byKey(const Key('empty-actions-tertiary')), findsOneWidget);
      expect(find.text('从课表导入'), findsOneWidget);
      expect(find.text('手动新建'), findsOneWidget);
      expect(find.text('稍后再说'), findsOneWidget);
      // 多动作优先：actionLabel/onAction 回退不渲染。
      expect(find.text('回退动作'), findsNothing);

      // 顺序：主 Filled 在上、次 Outlined 居中、文本按钮在下。
      final primaryTop = tester
          .getTopLeft(find.byKey(const Key('empty-actions-primary')))
          .dy;
      final secondaryTop = tester
          .getTopLeft(find.byKey(const Key('empty-actions-secondary')))
          .dy;
      final tertiaryTop = tester
          .getTopLeft(find.byKey(const Key('empty-actions-tertiary')))
          .dy;
      expect(primaryTop, lessThan(secondaryTop));
      expect(secondaryTop, lessThan(tertiaryTop));

      await tester.tap(find.byKey(const Key('empty-actions-primary')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('empty-actions-secondary')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('empty-actions-tertiary')));
      await tester.pumpAndSettle();
      expect(primaryTaps, 1);
      expect(secondaryTaps, 1);
      expect(textTaps, 1);
      expect(fallbackTaps, 0);
      expect(tester.takeException(), isNull);
    });
  });

  group('AppBadge', () {
    testWidgets('各 tone 与 filled: true 均渲染、文案正确，420 宽下无溢出', (tester) async {
      const expectedTones = [
        AppBadgeTone.neutral,
        AppBadgeTone.brand,
        AppBadgeTone.success,
        AppBadgeTone.warning,
        AppBadgeTone.danger,
        AppBadgeTone.info,
        AppBadgeTone.outline,
      ];
      expect(AppBadgeTone.values, expectedTones);

      await pumpApp(
        tester,
        page(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final tone in AppBadgeTone.values)
                    AppBadge(
                      key: ValueKey('badge-${tone.name}'),
                      label: tone.name,
                      tone: tone,
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final tone in AppBadgeTone.values)
                    AppBadge(
                      key: ValueKey('badge-filled-${tone.name}'),
                      label: '${tone.name}-filled',
                      tone: tone,
                      filled: true,
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              const Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  AppBadge(
                    key: Key('badge-with-icon'),
                    label: '带图标',
                    tone: AppBadgeTone.success,
                    icon: Icons.check,
                  ),
                ],
              ),
            ],
          ),
        ),
      );

      // 溢出会以 FlutterError 形式被测试框架捕获。
      expect(tester.takeException(), isNull);
      for (final tone in AppBadgeTone.values) {
        expect(find.byKey(ValueKey('badge-${tone.name}')), findsOneWidget);
        expect(find.text(tone.name), findsOneWidget);
        expect(
          find.byKey(ValueKey('badge-filled-${tone.name}')),
          findsOneWidget,
        );
        expect(find.text('${tone.name}-filled'), findsOneWidget);
      }
      expect(find.byKey(const Key('badge-with-icon')), findsOneWidget);
      expect(find.text('带图标'), findsOneWidget);
      expect(find.byIcon(Icons.check), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('labelKey 挂在文案 Text 上，可按 key 读文案', (tester) async {
      await pumpApp(
        tester,
        page(
          const AppBadge(
            key: Key('badge-host'),
            label: '刚刚好',
            tone: AppBadgeTone.success,
            labelKey: Key('badge-label'),
          ),
        ),
      );

      expect(find.byKey(const Key('badge-host')), findsOneWidget);
      expect(find.byKey(const Key('badge-label')), findsOneWidget);
      final label = tester.widget<Text>(find.byKey(const Key('badge-label')));
      expect(label.data, '刚刚好');
      expect(find.text('刚刚好'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('语义色：brand 实心/柔和、outline 软底与 danger 柔和底跟随亮色主题', (tester) async {
      await pumpApp(
        tester,
        page(
          const Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              AppBadge(
                key: Key('badge-brand-soft'),
                label: '推荐',
                tone: AppBadgeTone.brand,
              ),
              AppBadge(
                key: Key('badge-brand-filled'),
                label: '今日',
                tone: AppBadgeTone.brand,
                filled: true,
              ),
              AppBadge(
                key: Key('badge-outline'),
                label: '未设置',
                tone: AppBadgeTone.outline,
              ),
              AppBadge(
                key: Key('badge-danger'),
                label: '过期',
                tone: AppBadgeTone.danger,
              ),
            ],
          ),
        ),
      );

      final brandSoft = badgeDecoration(tester, const Key('badge-brand-soft'));
      // Mochi brand 柔和：紫软底（purpleSoft）+ purpleInk 字，无描边。
      expect(brandSoft.color, AppSemanticColors.light.purpleSoft);
      expect(brandSoft.color, const Color(0xFFF1ECFE));
      expect(brandSoft.border, isNull);
      expect(
        badgeText(tester, const Key('badge-brand-soft')).style?.color,
        AppSemanticColors.light.purpleInk,
      );

      final brandFilled = badgeDecoration(
        tester,
        const Key('badge-brand-filled'),
      );
      // Mochi brand 实心：purpleInk 底 + 白字。
      expect(brandFilled.color, AppSemanticColors.light.purpleInk);
      expect(brandFilled.color, const Color(0xFF6E45D9));
      expect(brandFilled.border, isNull);
      expect(
        badgeText(tester, const Key('badge-brand-filled')).style?.color,
        const Color(0xFFFFFFFF),
      );

      final outline = badgeDecoration(tester, const Key('badge-outline'));
      // Mochi outline：软底（track）+ ink2 字，无描边。
      expect(outline.color, MochiColors.light.track);
      expect(outline.color, const Color(0xFFEEF1F6));
      expect(outline.border, isNull, reason: 'Mochi 徽标无描边');
      expect(
        badgeText(tester, const Key('badge-outline')).style?.color,
        AppColors.lightOnVariant,
      );

      final danger = badgeDecoration(tester, const Key('badge-danger'));
      expect(danger.color, AppSemanticColors.light.dangerContainer);
      expect(danger.border, isNull);
      expect(
        badgeText(tester, const Key('badge-danger')).style?.color,
        AppSemanticColors.light.onDangerContainer,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('暗色主题下各 tone 仍可渲染，danger 切到暗色语义容器', (tester) async {
      await pumpApp(
        tester,
        page(
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final tone in AppBadgeTone.values)
                AppBadge(
                  key: ValueKey('dark-badge-${tone.name}'),
                  label: '暗-${tone.name}',
                  tone: tone,
                ),
            ],
          ),
        ),
        dark: true,
      );

      expect(tester.takeException(), isNull);
      for (final tone in AppBadgeTone.values) {
        expect(find.text('暗-${tone.name}'), findsOneWidget);
      }
      expect(
        badgeDecoration(tester, const ValueKey('dark-badge-danger')).color,
        AppSemanticColors.dark.dangerContainer,
      );
      expect(
        badgeText(tester, const ValueKey('dark-badge-danger')).style?.color,
        AppSemanticColors.dark.onDangerContainer,
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('AppSnackBar', () {
    testWidgets('各 tone 的语义图标与停留时长映射', (tester) async {
      late BuildContext captured;
      await pumpApp(
        tester,
        Scaffold(
          body: Builder(
            builder: (context) {
              captured = context;
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      SnackBar built(AppSnackTone tone) {
        return AppSnackBar.build(captured, '提示', tone: tone);
      }

      IconData? iconOf(AppSnackTone tone) {
        final row = built(tone).content as Row;
        return row.children.whereType<Icon>().single.icon;
      }

      expect(iconOf(AppSnackTone.neutral), UnipageIcons.info);
      expect(iconOf(AppSnackTone.success), UnipageIcons.checkCircle);
      expect(iconOf(AppSnackTone.warning), UnipageIcons.warning);
      expect(iconOf(AppSnackTone.danger), UnipageIcons.closeCircle);
      expect(iconOf(AppSnackTone.info), UnipageIcons.info);

      // Mochi Toast 底：亮色也用深卡（#1C1C1E），与 snackBarTheme 的 toastBg 一致。
      expect(
        built(AppSnackTone.neutral).backgroundColor,
        MochiColors.light.toastBg,
      );
      expect(
        built(AppSnackTone.success).backgroundColor,
        const Color(0xFF1C1C1E),
      );
      expect(built(AppSnackTone.success).duration, AppSnackBar.defaultDuration);
      expect(built(AppSnackTone.info).duration, AppSnackBar.defaultDuration);
      expect(built(AppSnackTone.danger).duration, AppSnackBar.errorDuration);
      expect(AppSnackBar.defaultDuration, const Duration(seconds: 3));
      expect(AppSnackBar.errorDuration, const Duration(seconds: 4));
      expect(tester.takeException(), isNull);
    });

    testWidgets('show 后 SnackBar 出现：文案与 success 语义图标可见', (tester) async {
      await pumpApp(
        tester,
        snackPage(message: '已保存', tone: AppSnackTone.success),
      );

      await tester.tap(find.byKey(const Key('show-snack')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300)); // 入场 250ms 完成

      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.text('已保存'), findsOneWidget);
      expect(find.byIcon(UnipageIcons.checkCircle), findsOneWidget);
      expect(tester.takeException(), isNull);

      await disposeSnackBars(tester);
    });

    testWidgets('action 按钮可点并触发回调，随后收起', (tester) async {
      var actionTaps = 0;
      await pumpApp(
        tester,
        snackPage(
          message: '已移出待办',
          actionLabel: '撤销',
          onAction: () => actionTaps++,
        ),
      );

      await tester.tap(find.byKey(const Key('show-snack')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(SnackBarAction), findsOneWidget);
      expect(find.text('撤销'), findsOneWidget);

      await tester.tap(find.text('撤销'));
      await tester.pump();
      expect(actionTaps, 1);
      await tester.pump(const Duration(milliseconds: 300)); // 点击动作后收起
      expect(find.byType(SnackBar), findsNothing);
      expect(tester.takeException(), isNull);

      await disposeSnackBars(tester);
    });

    testWidgets('replaceCurrent：立即替换当前提示，不用等 3s 停留结束', (tester) async {
      await pumpApp(
        tester,
        Scaffold(
          body: Builder(
            builder: (context) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FilledButton(
                      key: const Key('show-first'),
                      onPressed: () => AppSnackBar.show(context, '第一条提示'),
                      child: const Text('第一条'),
                    ),
                    FilledButton(
                      key: const Key('show-second'),
                      onPressed: () => AppSnackBar.show(
                        context,
                        '第二条提示',
                        tone: AppSnackTone.info,
                        replaceCurrent: true,
                      ),
                      child: const Text('第二条'),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('show-first')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('第一条提示'), findsOneWidget);
      expect(find.text('第二条提示'), findsNothing);

      await tester.tap(find.byKey(const Key('show-second')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300)); // 第一条退场 250ms
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300)); // 第二条入场 250ms
      expect(find.text('第一条提示'), findsNothing);
      expect(find.text('第二条提示'), findsOneWidget);
      expect(find.byIcon(UnipageIcons.info), findsOneWidget);
      expect(tester.takeException(), isNull);

      await disposeSnackBars(tester);
    });

    testWidgets('暗色主题下正常显示 danger 提示', (tester) async {
      await pumpApp(
        tester,
        snackPage(message: '保存失败，请再试一次', tone: AppSnackTone.danger),
        dark: true,
      );

      await tester.tap(find.byKey(const Key('show-snack')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.text('保存失败，请再试一次'), findsOneWidget);
      expect(find.byIcon(UnipageIcons.closeCircle), findsOneWidget);
      expect(tester.takeException(), isNull);

      await disposeSnackBars(tester);
    });

    testWidgets('减弱动效下仍能正常显示与清理', (tester) async {
      await pumpApp(
        tester,
        snackPage(message: '减弱动效提示', tone: AppSnackTone.success),
        reduceMotion: true,
      );

      await tester.tap(find.byKey(const Key('show-snack')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.text('减弱动效提示'), findsOneWidget);
      expect(find.byIcon(UnipageIcons.checkCircle), findsOneWidget);
      expect(tester.takeException(), isNull);

      await disposeSnackBars(tester);
    });
  });

  group('showAppBottomSheet / AppBottomSheet', () {
    testWidgets(
      '打开：入场有动画、拖拽条存在、title/subtitle/trailing/child 可见；pop 返回 ok 且退场有动画',
      (tester) async {
        await pumpApp(tester, const _SheetHost());
        expect(find.byType(AppBottomSheet), findsNothing);

        await tester.tap(find.byKey(const Key('open-sheet')));
        await tester.pump(); // 路由入场首帧
        await tester.pump(
          const Duration(milliseconds: 100),
        ); // 280ms easeDrawer 进行中
        expect(find.byType(AppBottomSheet), findsOneWidget);
        final midTop = tester.getTopLeft(find.byType(AppBottomSheet)).dy;

        await tester.pumpAndSettle();
        final openTop = tester.getTopLeft(find.byType(AppBottomSheet)).dy;
        // 从下方滑入：100ms 时还没到位，settle 后才到最终位置。
        expect(midTop, greaterThan(openTop));

        // title / subtitle / trailing / child 都渲染。
        expect(find.text('今天的搭配'), findsOneWidget);
        expect(find.text('按天气与课表挑一套'), findsOneWidget);
        expect(find.byKey(const Key('sheet-trailing')), findsOneWidget);
        expect(find.text('挑选结果会用于今天的首页推荐'), findsOneWidget);
        expect(find.byKey(const Key('sheet-confirm')), findsOneWidget);
        expect(tester.takeException(), isNull);

        // 拖拽条：默认开启，并且真的画出了 36×4 的圆角把手。
        final bottomSheet = tester.widget<BottomSheet>(
          find.byType(BottomSheet),
        );
        expect(bottomSheet.showDragHandle, isTrue);
        final handle = find.descendant(
          of: find.byType(BottomSheet),
          matching: find.byWidgetPredicate((widget) {
            if (widget is! DecoratedBox) return false;
            final decoration = widget.decoration;
            return decoration is BoxDecoration &&
                decoration.borderRadius == BorderRadius.circular(2);
          }),
        );
        expect(handle, findsOneWidget);
        expect(tester.getSize(handle), const Size(36, 4));

        // 尾部操作可点。
        await tester.tap(find.byKey(const Key('sheet-trailing')));
        await tester.pumpAndSettle();
        expect(
          tester.state<_SheetHostState>(find.byType(_SheetHost)).trailingTaps,
          1,
        );

        // 关闭：点击确认 → Navigator.pop('ok')，140ms 退场期间仍在树上且正在下移。
        final beforeCloseTop = tester
            .getTopLeft(find.byType(AppBottomSheet))
            .dy;
        await tester.tap(find.byKey(const Key('sheet-confirm')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.byType(AppBottomSheet), findsOneWidget);
        final closingTop = tester.getTopLeft(find.byType(AppBottomSheet)).dy;
        expect(closingTop, greaterThan(beforeCloseTop));

        await tester.pumpAndSettle();
        expect(find.byType(AppBottomSheet), findsNothing);
        expect(find.byKey(const Key('sheet-result')), findsOneWidget);
        expect(find.text('返回：ok'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('长内容 + scrollable：420x950 下不溢出，可滚到最后一项', (tester) async {
      await pumpApp(tester, const _SheetHost(longContent: true));

      await tester.tap(find.byKey(const Key('open-sheet')));
      await tester.pumpAndSettle();
      expect(find.byType(AppBottomSheet), findsOneWidget);
      expect(find.text('今天的搭配'), findsOneWidget);
      expect(tester.takeException(), isNull);

      final scrollable = find.descendant(
        of: find.byType(AppBottomSheet),
        matching: find.byType(Scrollable),
      );
      expect(scrollable, findsOneWidget);

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('sheet-item-19')),
        200,
        scrollable: scrollable,
      );
      await tester.pumpAndSettle();
      final lastItem = tester.getRect(
        find.byKey(const ValueKey('sheet-item-19')),
      );
      expect(lastItem.top, greaterThanOrEqualTo(0));
      expect(lastItem.bottom, lessThanOrEqualTo(950));
      expect(tester.takeException(), isNull);

      // 返回并关闭弹层。
      Navigator.of(tester.element(find.byKey(const ValueKey('sheet-item-19'))))
          .pop();
      await tester.pumpAndSettle();
      expect(find.byType(AppBottomSheet), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('减弱动效下仍可打开、确认返回并关闭', (tester) async {
      await pumpApp(tester, const _SheetHost(), reduceMotion: true);

      await tester.tap(find.byKey(const Key('open-sheet')));
      await tester.pumpAndSettle();
      expect(find.byType(AppBottomSheet), findsOneWidget);
      expect(find.text('今天的搭配'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byKey(const Key('sheet-confirm')));
      await tester.pumpAndSettle();
      expect(find.byType(AppBottomSheet), findsNothing);
      expect(find.text('返回：ok'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('减弱动效（disableAnimations）', () {
    testWidgets('AppCard 及通用组件不崩、仍可点，卡片按压不缩放', (tester) async {
      var cardTaps = 0;
      var headerTaps = 0;
      var actionTaps = 0;
      await pumpApp(
        tester,
        page(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppCard(
                key: const Key('reduce-card'),
                onTap: () => cardTaps++,
                child: const Text('仍可点的卡片'),
              ),
              SectionHeader(
                title: '分区标题',
                subtitle: '副标题',
                trailing: TextButton(
                  key: const Key('reduce-trailing'),
                  onPressed: () => headerTaps++,
                  child: const Text('操作'),
                ),
              ),
              EmptyState(
                icon: Icons.inbox_outlined,
                title: '暂无内容',
                message: '稍后再试',
                actionLabel: '重试',
                actionKey: const Key('reduce-empty-action'),
                onAction: () => actionTaps++,
                compact: true,
              ),
              const AppBadge(label: '示例', tone: AppBadgeTone.brand),
            ],
          ),
        ),
        reduceMotion: true,
      );
      expect(tester.takeException(), isNull);

      // 按下卡片：减弱动效下不缩放，抬起仍触发 onTap。
      final gesture = await tester.startGesture(
        tester.getCenter(find.byKey(const Key('reduce-card'))),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      final scale = tester
          .widget<AnimatedScale>(
            find.descendant(
              of: find.byKey(const Key('reduce-card')),
              matching: find.byType(AnimatedScale),
            ),
          )
          .scale;
      expect(scale, 1.0);
      await gesture.up();
      await tester.pumpAndSettle();
      expect(cardTaps, 1);

      await tester.tap(find.byKey(const Key('reduce-card')));
      await tester.pumpAndSettle();
      expect(cardTaps, 2);

      await tester.tap(find.byKey(const Key('reduce-trailing')));
      await tester.pumpAndSettle();
      expect(headerTaps, 1);

      await tester.tap(find.byKey(const Key('reduce-empty-action')));
      await tester.pumpAndSettle();
      expect(actionTaps, 1);
      expect(tester.takeException(), isNull);
    });
  });
}

/// 底部弹层测试宿主：按钮打开 sheet，把返回值显示出来，并记录 trailing 点击。
class _SheetHost extends StatefulWidget {
  const _SheetHost({this.longContent = false});

  final bool longContent;

  @override
  State<_SheetHost> createState() => _SheetHostState();
}

class _SheetHostState extends State<_SheetHost> {
  String? result;
  int trailingTaps = 0;

  Future<void> _open() async {
    final value = await showAppBottomSheet<String>(
      context,
      builder: (sheetContext) {
        return AppBottomSheet(
          title: '今天的搭配',
          subtitle: '按天气与课表挑一套',
          trailing: TextButton(
            key: const Key('sheet-trailing'),
            onPressed: () => setState(() => trailingTaps++),
            child: const Text('重置'),
          ),
          scrollable: widget.longContent,
          child: widget.longContent
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < 20; i++)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.xs,
                        ),
                        child: Text(
                          '第 ${i + 1} 项',
                          key: ValueKey('sheet-item-$i'),
                        ),
                      ),
                  ],
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text('挑选结果会用于今天的首页推荐'),
                    const SizedBox(height: AppSpacing.lg),
                    FilledButton(
                      key: const Key('sheet-confirm'),
                      onPressed: () => Navigator.of(sheetContext).pop('ok'),
                      child: const Text('就这套'),
                    ),
                  ],
                ),
        );
      },
    );
    if (!mounted) return;
    setState(() => result = value);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FilledButton(
              key: const Key('open-sheet'),
              onPressed: _open,
              child: const Text('打开弹层'),
            ),
            if (result != null)
              Text('返回：$result', key: const Key('sheet-result')),
          ],
        ),
      ),
    );
  }
}
