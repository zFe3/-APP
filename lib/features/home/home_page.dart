import 'package:flutter_riverpod/flutter_riverpod.dart';
// Flutter 自带一个同名的 Feedback（触感反馈），这里说的是穿衣反馈，藏掉前者的。
import 'package:material_ui/material_ui.dart' hide Feedback;

import '../../app/design_tokens.dart';
import '../../app/providers.dart';
import '../../app/widgets/app_widgets.dart';
import '../../core/constants/enums.dart';
import '../guide/guide_anchors.dart';
import '../guide/guide_content.dart';
import '../guide/guide_controller.dart';
import '../help/help_content.dart';
import '../help/help_sheet.dart';
import '../settings/settings_page.dart';
import '../todo/todo_page.dart';
import '../wardrobe/wardrobe_page.dart';
import 'widgets/focus_card.dart';
import 'widgets/todo_card.dart';
import 'widgets/today_outfit_section.dart';
import 'widgets/weather_card.dart';

/// 首页 = 晨报第一屏：天气 + 今天穿什么。
class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  final ScrollController _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final weather = ref.watch(weatherProvider);
    final city = ref.watch(defaultCityProvider).value;
    // 与穿搭卡同一个"现在"：天气卡当前天气现象/气温/体感与穿搭卡对齐。
    final now = ref.watch(outfitClockProvider)();
    final theme = Theme.of(context);

    // 引导换步时把目标锚点滚进可视区；只做滚动，不接管引导状态。
    ref.listen<GuideSession?>(guideControllerProvider, (previous, next) {
      if (next == null) return;
      final index = next.stepIndex.clamp(0, kGuideSteps.length - 1);
      final step = kGuideSteps[index];
      if (step.page != GuideStepPage.home) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _revealGuideStep(step);
      });
    });

    return Scaffold(
      appBar: AppBar(
        title: Text(city?.name ?? '今日'),
        actions: [
          GuideAnchor(
            id: GuideAnchorIds.homeAppBarWardrobe,
            child: IconButton(
              tooltip: '衣柜',
              onPressed: () => _openWardrobe(context),
              icon: const Icon(Icons.checkroom),
            ),
          ),
          IconButton(
            tooltip: '刷新天气',
            onPressed: () => ref.invalidate(weatherProvider),
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            key: const Key('home-todo-button'),
            tooltip: '待办',
            onPressed: () => openTodoPage(context),
            icon: const Icon(Icons.checklist_rounded),
          ),
          GuideAnchor(
            id: GuideAnchorIds.homeAppBarSettings,
            child: IconButton(
              tooltip: '设置',
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const SettingsPage()),
              ),
              icon: const Icon(Icons.settings_outlined),
            ),
          ),
          AppHelpButton(
            key: const ValueKey('app-help-button'),
            onPressed: () => showPageHelp(context, HelpPage.home),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(weatherProvider);
          await ref.read(weatherProvider.future);
        },
        child: ListView(
          controller: _scroll,
          padding: AppSpacing.pagePadding,
          children: [
            GuideAnchor(
              id: GuideAnchorIds.homeWeather,
              child: weather.when(
                loading: () => const _LoadingCard(),
                error: (e, _) => _ErrorCard(
                  message: '天气加载出错',
                  onRetry: () => ref.invalidate(weatherProvider),
                ),
                data: (result) {
                  if (result == null) {
                    return const _ErrorCard(message: '还没有选择城市');
                  }
                  return WeatherCard(
                    result: result,
                    cityName: city?.name ?? '当前城市',
                    onRetry: () => ref.invalidate(weatherProvider),
                    now: now,
                  );
                },
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            const _PeSelector(),
            const SizedBox(height: AppSpacing.md),
            const GuideAnchor(
              id: GuideAnchorIds.homeOutfit,
              child: TodayOutfitSection(),
            ),
            const SizedBox(height: AppSpacing.md),
            const GuideAnchor(
              id: GuideAnchorIds.homeTodo,
              child: HomeTodoCard(),
            ),
            const SizedBox(height: AppSpacing.md),
            const GuideAnchor(
              id: GuideAnchorIds.homeFocus,
              child: HomeFocusCard(),
            ),
            const SizedBox(height: AppSpacing.xl),
            Text(
              '推荐基于「体温需求 ≈ 衣物热阻」的估算模型，'
              '参数尚未用真实反馈标定，仅供参考。',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  /// 引导换到首页某一步时，把对应锚点滚进可视区（不播持续动画、失败不崩）。
  ///
  /// - 待办步：待办卡在首页下方，`ListView` 懒构建，先跳到最底把卡片建出来，
  ///   下一帧再把 `home-todo` 对齐到顶部；拿不到锚点就停在最底。
  /// - 其它步：有 `scrollAnchor` 且已挂载就对齐；否则回到顶部。
  void _revealGuideStep(GuideStep step) {
    try {
      if (!_scroll.hasClients) return;
      if (step.id == 'todo') {
        _scroll.jumpTo(_scroll.position.maxScrollExtent);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _ensureAnchorVisible(GuideAnchorIds.homeTodo);
        });
        return;
      }
      final anchor = step.scrollAnchor;
      if (anchor == null) {
        _scroll.jumpTo(0);
        return;
      }
      if (!_ensureAnchorVisible(anchor) && _scroll.hasClients) {
        _scroll.jumpTo(0);
      }
    } catch (_) {
      // 滚动只是辅助；任何异常都不影响引导继续。
    }
  }

  /// 把已挂载的锚点对齐到视口顶部；未挂载/失败返回 false。
  bool _ensureAnchorVisible(String id) {
    try {
      final anchorContext = GuideAnchors.keyOf(id).currentContext;
      if (anchorContext == null) return false;
      Scrollable.ensureVisible(
        anchorContext,
        alignment: 0.0,
        duration: Duration.zero,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  void _openWardrobe(BuildContext context) {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const WardrobePage()));
  }
}

/// 今天有没有体育课。写在穿搭卡上面一行，因为它改的是"今天穿什么"本身：
/// 室外体育课要能热身之后脱掉一层，室内体育课则按供暖之后的温度算。
///
/// 无条件渲染在天气卡之后（空衣柜/缺天气时也在），所以 `home_pe_week_test`
/// 在 800×600、`home_laundry_drag_test` 在 420×1200 都找得到、点得到。
class _PeSelector extends ConsumerWidget {
  const _PeSelector();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selection = ref.watch(peTodayProvider);
    final auto = ref.watch(todayPeProvider);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    /// 紧凑版 ChoiceChip：字号/内边距显式收紧（不依赖 AppTheme，测试裸 MaterialApp
    /// 也放得下三枚 chip + 图标同一行）；`showCheckmark: false` 避免选中时宽度突变。
    ChoiceChip chip(String label, PeVenue? value) {
      final selected = selection.overridden && selection.venue == value;
      return ChoiceChip(
        label: Text(label),
        selected: selected,
        showCheckmark: false,
        visualDensity: VisualDensity.compact,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xs,
          vertical: AppSpacing.xs,
        ),
        labelPadding: const EdgeInsets.symmetric(horizontal: 2),
        labelStyle: theme.textTheme.labelMedium?.copyWith(
          fontWeight: FontWeight.w600,
          height: 1.2,
          color: selected ? scheme.onSurface : scheme.onSurfaceVariant,
        ),
        side: BorderSide(
          color: selected ? scheme.primary : scheme.outlineVariant,
        ),
        onSelected: (_) =>
            ref.read(peTodayProvider.notifier).choose(selected ? null : value),
      );
    }

    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        // 图标与第一枚 chip 绑在同一组里：换行时图标也不会孤零零占一行。
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.school_outlined,
              size: 16,
              color: scheme.onSurfaceVariant,
            ),
            const SizedBox(width: AppSpacing.xs),
            chip('今天没体育课', null),
          ],
        ),
        chip('体育课 · 室内', PeVenue.indoor),
        chip('体育课 · 室外', PeVenue.outdoor),
        if (!selection.overridden && auto != null)
          AppBadge(
            label: '按课表：${auto == PeVenue.outdoor ? '室外' : '室内'}',
            icon: Icons.event_available_outlined,
            tone: AppBadgeTone.brand,
          ),
      ],
    );
  }
}

class _LoadingCard extends StatelessWidget {
  const _LoadingCard();

  @override
  Widget build(BuildContext context) => AppCard(
    padding: EdgeInsets.zero,
    child: SizedBox(
      height: 180,
      child: const Center(child: CircularProgressIndicator()),
    ),
  );
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => AppCard(
    padding: EdgeInsets.zero,
    child: EmptyState(
      icon: onRetry == null
          ? Icons.location_off_outlined
          : Icons.cloud_off_outlined,
      title: message,
      compact: true,
      padding: const EdgeInsets.all(AppSpacing.xxl),
      actions: onRetry == null
          ? null
          : [
              PressScale(
                child: OutlinedButton(
                  onPressed: onRetry,
                  child: const Text('重试'),
                ),
              ),
            ],
    ),
  );
}
