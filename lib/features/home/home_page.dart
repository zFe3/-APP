import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/design_tokens.dart';
import '../../app/icons/unipage_icons.dart';
import '../../app/providers.dart';
import '../../app/widgets/app_widgets.dart';
import '../../core/constants/enums.dart';
import '../../domain/timetable/week_mask.dart';
import '../guide/guide_anchors.dart';
import '../guide/guide_content.dart';
import '../guide/guide_controller.dart';
import '../guide/guide_reveal.dart';
import '../help/help_content.dart';
import 'widgets/today_outfit_section.dart';
import 'widgets/todo_card.dart';
import 'widgets/weather_card.dart';

/// 今天页（壳层「今天」Tab 根页）：天气 hero → 体育课行 → 今天穿什么 → 今日安排。
///
/// 顶栏只留 `?`（左上）+ 城市/今天 + 刷新天气；无铃铛/衣橱/待办/设置图标，
/// 无专注卡；下拉刷新保留；引导锚点 `homeWeather` / `homeOutfit` / `homeTodo`
/// 保留，整页用 `GuideScrollArea` 登记主滚动体。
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
    // 与穿搭卡、天气 hero 同一个「现在」：当前天气现象/气温/体感对齐。
    final now = ref.watch(outfitClockProvider)();
    final semester = ref.watch(scheduleSemesterProvider).value;
    final semesterStart = parseDateOnly(semester?.start);
    final subtitle = _homeSubtitle(
      now: now,
      semesterStart: semesterStart,
      cityName: city?.name,
    );
    final theme = Theme.of(context);
    final mochi = AppThemeTokens.of(context).mochi;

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
      appBar: AppPageAppBar(
        title: Text(
          city?.name ?? '今天',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        helpPage: HelpPage.home,
        actions: [
          MochiCircleIconButton(
            key: const Key('home-refresh-weather'),
            icon: UnipageIcons.refresh,
            tooltip: '刷新天气',
            onPressed: () => ref.invalidate(weatherProvider),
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
              // 待办等首屏外的锚点，洞与定位才稳定。
              scrollCacheExtent: const ScrollCacheExtent.pixels(2400),
              padding: AppSpacing.pagePadding.copyWith(
                bottom: AppSpacing.pagePadding.bottom + inset,
              ),
              children: [
                MochiLargeTitle(
                  title: '今天',
                  subtitle: subtitle,
                  titleKey: const Key('home-title'),
                  subtitleKey: const Key('home-subtitle'),
                ),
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
                        cityName: city?.name ?? '',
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
                const SizedBox(height: AppSpacing.xl),
                Text(
                  '推荐基于「体温需求 ≈ 衣物热阻」的估算模型，'
                  '参数尚未用真实反馈标定，仅供参考。',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(color: mochi.ink2),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

const _weekdayNames = ['一', '二', '三', '四', '五', '六', '日'];

/// 大标题副文：`12月28日 周一 · 第 17 周 · 大连`。
///
/// 日期/星期按 `outfitClockProvider`；有开学日才拼「第 N 周」；有默认城市才拼城市。
String _homeSubtitle({
  required DateTime now,
  required DateTime? semesterStart,
  required String? cityName,
}) {
  final parts = <String>[
    '${now.month}月${now.day}日 周${_weekdayNames[now.weekday - 1]}',
  ];
  if (semesterStart != null) {
    final week = weekNumberFor(now, semesterStart);
    if (week >= 1) parts.add('第 $week 周');
  }
  final city = cityName?.trim() ?? '';
  if (city.isNotEmpty) parts.add(city);
  return parts.join(' · ');
}

/// 今天有没有体育课。写在穿搭卡上面一行，因为它改的是"今天穿什么"本身：
/// 室外体育课要能热身之后脱掉一层，室内体育课则按供暖之后的温度算。
///
/// 无条件渲染在天气 hero 之后（空衣柜/缺天气时也在），所以 `home_pe_week_test`
/// 在 800×600、`home_laundry_drag_test` 在 420×1200 都找得到、点得到。
class _PeSelector extends ConsumerWidget {
  const _PeSelector();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selection = ref.watch(peTodayProvider);
    final auto = ref.watch(todayPeProvider);
    final theme = Theme.of(context);
    final mochi = AppThemeTokens.of(context).mochi;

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
          color: selected ? mochi.ink : mochi.ink2,
        ),
        side: BorderSide(color: selected ? mochi.primary : mochi.divider),
        onSelected: (_) =>
            ref.read(peTodayProvider.notifier).choose(selected ? null : value),
      );
    }

    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        // 图标块与第一枚 chip 绑在同一组里：换行时图标也不会孤零零占一行。
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const MochiIconBlock(
              icon: UnipageIcons.activity,
              tone: MochiIconTone.green,
              semanticLabel: '体育课',
            ),
            const SizedBox(width: AppSpacing.sm),
            chip('今天没体育课', null),
          ],
        ),
        chip('体育课 · 室内', PeVenue.indoor),
        chip('体育课 · 室外', PeVenue.outdoor),
        if (!selection.overridden && auto != null)
          AppBadge(
            label: '按课表：${auto == PeVenue.outdoor ? '室外' : '室内'}',
            icon: UnipageIcons.calendarCheck,
            tone: AppBadgeTone.brand,
          ),
      ],
    );
  }
}

class _LoadingCard extends StatelessWidget {
  const _LoadingCard();

  @override
  Widget build(BuildContext context) => MochiGroupCard(
    padding: EdgeInsets.zero,
    child: const SizedBox(
      height: 180,
      child: Center(child: CircularProgressIndicator()),
    ),
  );
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => MochiGroupCard(
    padding: EdgeInsets.zero,
    child: MochiErrorState(
      icon: onRetry == null ? UnipageIcons.mapPin : UnipageIcons.weatherUnknown,
      title: message,
      compact: true,
      onRetry: onRetry,
    ),
  );
}
