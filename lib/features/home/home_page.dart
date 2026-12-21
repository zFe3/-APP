import 'package:flutter_riverpod/flutter_riverpod.dart';
// Flutter 自带一个同名的 Feedback（触感反馈），这里说的是穿衣反馈，藏掉前者的。
import 'package:material_ui/material_ui.dart' hide Feedback;

import '../../app/providers.dart';
import '../../core/constants/enums.dart';
import '../laundry/laundry_basket_button.dart';
import '../settings/settings_page.dart';
import '../todo/todo_page.dart';
import '../wardrobe/wardrobe_page.dart';
import 'widgets/focus_card.dart';
import 'widgets/todo_card.dart';
import 'widgets/today_outfit_section.dart';
import 'widgets/weather_card.dart';

/// 首页 = 晨报第一屏：天气 + 今天穿什么。
class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final weather = ref.watch(weatherProvider);
    final city = ref.watch(defaultCityProvider).value;
    // 与穿搭卡同一个"现在"：天气卡当前天气现象/气温/体感与穿搭卡对齐。
    final now = ref.watch(outfitClockProvider)();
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
                  now: now,
                );
              },
            ),
            const SizedBox(height: 12),
            const _PeSelector(),
            const SizedBox(height: 10),
            const _LaundryEntryRow(),
            const SizedBox(height: 6),
            const TodayOutfitSection(),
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
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const WardrobePage()));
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
        onSelected: (_) =>
            ref.read(peTodayProvider.notifier).choose(selected ? null : value),
      );
    }

    return Wrap(
      spacing: 8,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Icon(
          Icons.school_outlined,
          size: 16,
          color: theme.colorScheme.onSurfaceVariant,
        ),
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
class _LaundryEntryRow extends ConsumerWidget {
  const _LaundryEntryRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locked = ref.watch(outfitLockProvider).value != null;
    final deck = ref.watch(outfitDeckProvider).value;
    final showHint = locked || (deck?.isNotEmpty ?? false);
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

class _LoadingCard extends StatelessWidget {
  const _LoadingCard();

  @override
  Widget build(BuildContext context) => Card(
      margin: EdgeInsets.zero,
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
