import 'package:flutter_riverpod/flutter_riverpod.dart';
// Flutter 自带一个同名的 Feedback（触感反馈），这里说的是穿衣反馈，藏掉前者的。
import 'package:material_ui/material_ui.dart' hide Feedback;

import '../../app/providers.dart';
import '../../core/constants/enums.dart';
import '../../domain/outfit_service.dart';
import '../laundry/laundry_basket_button.dart';
import '../settings/settings_page.dart';
import '../todo/todo_page.dart';
import '../wardrobe/wardrobe_page.dart';
import 'widgets/focus_card.dart';
import 'widgets/outfit_card.dart';
import 'widgets/todo_card.dart';
import 'widgets/weather_card.dart';

/// 首页 = 晨报第一屏：天气 + 今天穿什么。
class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final weather = ref.watch(weatherProvider);
    final outfitDeck = ref.watch(outfitDeckProvider);
    final city = ref.watch(defaultCityProvider).value;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(city?.name ?? '今日'),
        actions: [
          IconButton(
            tooltip: '衣柜',
            onPressed: () => _openWardrobe(context),
            icon: const Icon(Icons.checkroom),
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
          IconButton(
            tooltip: '设置',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const SettingsPage()),
            ),
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(weatherProvider);
          await ref.read(weatherProvider.future);
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            weather.when(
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
                );
              },
            ),
            const SizedBox(height: 12),
            const _PeSelector(),
            const SizedBox(height: 10),
            _LaundryEntryRow(
              showHint: (outfitDeck.value?.isNotEmpty ?? false),
            ),
            const SizedBox(height: 6),
            outfitDeck.when(
              loading: () => const _LoadingCard(height: 140),
              error: (e, _) => OutfitEmptyCard(
                reason: '穿搭计算失败：${e.runtimeType}',
                onSetUp: () => _openWardrobe(context),
              ),
              data: (deck) => deck.isEmpty
                  ? OutfitEmptyCard(onSetUp: () => _openWardrobe(context))
                  : _OutfitPager(
                      deck: deck,
                      onAdjust: () => _openWardrobe(context),
                    ),
            ),
            const SizedBox(height: 12),
            const HomeTodoCard(),
            const SizedBox(height: 12),
            const HomeFocusCard(),
            const SizedBox(height: 20),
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

  void _openWardrobe(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const WardrobePage()),
    );
  }
}

/// 今天有没有体育课。写在穿搭卡上面一行，因为它改的是"今天穿什么"本身：
/// 室外体育课要能热身之后脱掉一层，室内体育课则按供暖之后的温度算。
class _PeSelector extends ConsumerWidget {
  const _PeSelector();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selection = ref.watch(peTodayProvider);
    final auto = ref.watch(todayPeProvider);
    final theme = Theme.of(context);

    Widget chip(String label, PeVenue? value) {
      final selected = selection.overridden && selection.venue == value;
      return ChoiceChip(
        label: Text(label),
        selected: selected,
        visualDensity: VisualDensity.compact,
        labelStyle: theme.textTheme.bodySmall,
        onSelected: (_) => ref
            .read(peTodayProvider.notifier)
            .choose(selected ? null : value),
      );
    }

    return Wrap(
      spacing: 8,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Icon(Icons.school_outlined,
            size: 16, color: theme.colorScheme.onSurfaceVariant),
        chip('今天没体育课', null),
        chip('体育课 · 室内', PeVenue.indoor),
        chip('体育课 · 室外', PeVenue.outdoor),
        if (!selection.overridden && auto != null)
          Text(
            '按课表：${auto == PeVenue.outdoor ? '室外' : '室内'}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.primary,
            ),
          ),
      ],
    );
  }
}

/// 脏衣篓入口放在穿搭推荐旁边（不在 AppBar，也不在衣柜页 AppBar）。
///
/// 有推荐时提示可以长按衣服拖进篮子；衣柜为空 / 全在洗时也保留入口，
/// 否则把最后一件外套放进脏衣篓后就再也进不去洗衣服了。
class _LaundryEntryRow extends StatelessWidget {
  const _LaundryEntryRow({required this.showHint});

  final bool showHint;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.end,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      runSpacing: 4,
      children: [
        if (showHint)
          Text(
            '长按衣服拖进脏衣篓',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
        const LaundryBasketButton(),
      ],
    );
  }
}

/// 穿搭卡 + 「换一套」分页。
///
/// 候选一变（换城市、切体育课、改了衣柜）就回到第一套——否则用户会停在
/// 上一座城市的第三套方案上，看着像新城市的推荐。
class _OutfitPager extends StatefulWidget {
  const _OutfitPager({required this.deck, this.onAdjust});

  final List<OutfitRecommendation> deck;
  final VoidCallback? onAdjust;

  @override
  State<_OutfitPager> createState() => _OutfitPagerState();
}

class _OutfitPagerState extends State<_OutfitPager> {
  int _index = 0;

  @override
  void didUpdateWidget(_OutfitPager oldWidget) {
    super.didUpdateWidget(oldWidget);
    final before = oldWidget.deck.first.solution.garmentSignature;
    final now = widget.deck.first.solution.garmentSignature;
    if (before != now) _index = 0;
  }

  @override
  Widget build(BuildContext context) {
    final deck = widget.deck;
    final i = _index < deck.length ? _index : 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutfitCard(
          rec: deck[i],
          onAdjust: widget.onAdjust,
          onShuffle: deck.length > 1
              ? () => setState(() => _index = (i + 1) % deck.length)
              : null,
          shuffleHint: deck.length > 1 ? '${i + 1}/${deck.length}' : null,
        ),
        const SizedBox(height: 10),
        _FeedbackBar(rec: deck[i]),
      ],
    );
  }
}

/// 一句话反馈。只有三个选项，因为用户早上没耐心点五星量表；
/// 「刚刚好」也要记——不记就不知道哪些温度段是准的。
///
/// 评价是**针对某一件穿搭**的：换一套之后评价跟着那一套走，不会串。
class _FeedbackBar extends ConsumerWidget {
  const _FeedbackBar({required this.rec});

  final OutfitRecommendation rec;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final vote = ref.watch(outfitFeedbackProvider);
    final mine = vote != null && vote.key == outfitVoteKey(rec);

    return Column(
      children: [
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('这身怎么样？', style: theme.textTheme.bodySmall),
            for (final f in const [
              Feedback.slightlyCold,
              Feedback.justRight,
              Feedback.slightlyHot,
            ])
              ActionChip(
                label: Text(_feedbackLabel(f)),
                onPressed: () => ref
                    .read(outfitFeedbackProvider.notifier)
                    .submit(rec: rec, feedback: f),
              ),
          ],
        ),
        if (mine)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              '已记下：${_feedbackLabel(vote.feedback)}，按这个重新算了一版',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
          ),
      ],
    );
  }

  String _feedbackLabel(Feedback f) => switch (f) {
        Feedback.veryCold => '很冷',
        Feedback.slightlyCold => '有点冷',
        Feedback.justRight => '正好',
        Feedback.slightlyHot => '有点热',
        Feedback.veryHot => '很热',
      };
}

class _LoadingCard extends StatelessWidget {
  const _LoadingCard({this.height = 180});

  final double height;

  @override
  Widget build(BuildContext context) => Card(
        margin: EdgeInsets.zero,
        child: SizedBox(
          height: height,
          child: const Center(child: CircularProgressIndicator()),
        ),
      );
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Text(message, style: Theme.of(context).textTheme.titleSmall),
              if (onRetry != null) ...[
                const SizedBox(height: 12),
                OutlinedButton(onPressed: onRetry, child: const Text('重试')),
              ],
            ],
          ),
        ),
      );
}
