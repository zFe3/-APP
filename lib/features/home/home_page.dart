import 'package:flutter_riverpod/flutter_riverpod.dart';
// Flutter 自带一个同名的 Feedback（触感反馈），这里说的是穿衣反馈，藏掉前者的。
import 'package:material_ui/material_ui.dart' hide Feedback;
import '../../app/icons/phosphor_icons.dart';

import '../../app/design_tokens.dart';
import '../../app/providers.dart';
import '../../app/widgets/app_widgets.dart';
import '../../core/constants/enums.dart';
import '../guide/guide_anchors.dart';
import '../guide/guide_content.dart';
import '../guide/guide_controller.dart';
import '../guide/guide_reveal.dart';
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

    // 引导宿主在树里时由宿主统一做逐帧测量 + 卡片感知定位；这里只服务
    // 「没有宿主」的单页/嵌入场景（如帮助页测试单独挂 HomePage）：换步后按
    // 当前步骤做一次基础定位（没有卡片 → 以视口底为界，见 revealGuideStep）。
    ref.listen<GuideSession?>(guideControllerProvider, (previous, next) {
      if (next == null || guideHostAttached) return;
      final index = next.stepIndex.clamp(0, kGuideSteps.length - 1);
      final step = kGuideSteps[index];
      if (step.page != GuideStepPage.home) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        revealGuideStep(step: step, cardTop: null);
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
              icon: const Icon(PhosphorRegular.coatHanger),
            ),
          ),
          IconButton(
            tooltip: '刷新天气',
            onPressed: () => ref.invalidate(weatherProvider),
            icon: const Icon(PhosphorRegular.arrowsClockwise),
          ),
          IconButton(
            key: const Key('home-todo-button'),
            tooltip: '待办',
            onPressed: () => openTodoPage(context),
            icon: const Icon(PhosphorRegular.listChecks),
          ),
          GuideAnchor(
            id: GuideAnchorIds.homeAppBarSettings,
            child: IconButton(
              tooltip: '设置',
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const SettingsPage()),
              ),
              icon: const Icon(PhosphorRegular.gear),
            ),
          ),
          AppHelpButton(
            key: const ValueKey('app-help-button'),
            onPressed: () => showPageHelp(context, HelpPage.home),
          ),
        ],
      ),
      // 引导换步 / 滚动时由宿主按卡片实际顶边把目标滚进「卡片以上可见区」；
      // 这里只登记主滚动体，并把卡片高度留到列表底部（内容能滚到卡片上方）。
      body: GuideScrollArea(
        page: GuideStepPage.home,
        controller: _scroll,
        child: ValueListenableBuilder<double>(
          valueListenable: guideCardBottomInset,
          builder: (context, inset, _) => RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(weatherProvider);
              await ref.read(weatherProvider.future);
            },
            child: ListView(
              controller: _scroll,
              // 首页内容不长：整页常驻（≈ 内容总高），引导才量得到/滚得到
              // 待办、专注等首屏外的锚点，洞与定位才稳定。
              scrollCacheExtent: const ScrollCacheExtent.pixels(2400),
              padding: AppSpacing.pagePadding.copyWith(
                bottom: AppSpacing.pagePadding.bottom + inset,
              ),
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
        ),
      ),
    );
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
              PhosphorRegular.graduationCap,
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
            icon: PhosphorRegular.calendarCheck,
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
          ? PhosphorRegular.mapPin
          : PhosphorRegular.cloudX,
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
