import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/constants/enums.dart';
import '../settings/settings_page.dart';
import '../wardrobe/wardrobe_page.dart';
import 'widgets/outfit_card.dart';
import 'widgets/weather_card.dart';

/// 首页 = 晨报第一屏：天气 + 今天穿什么。
class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final weather = ref.watch(weatherProvider);
    final outfit = ref.watch(outfitProvider);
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
            outfit.when(
              loading: () => const _LoadingCard(height: 140),
              error: (e, _) => OutfitEmptyCard(
                reason: '穿搭计算失败：${e.runtimeType}',
                onSetUp: () => _openWardrobe(context),
              ),
              data: (rec) => rec == null
                  ? OutfitEmptyCard(onSetUp: () => _openWardrobe(context))
                  : OutfitCard(
                      rec: rec,
                      onAdjust: () => _openWardrobe(context),
                    ),
            ),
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
    final pe = ref.watch(peTodayProvider);
    final theme = Theme.of(context);

    Widget chip(String label, PeVenue? value) => ChoiceChip(
          label: Text(label),
          selected: pe == value,
          visualDensity: VisualDensity.compact,
          labelStyle: theme.textTheme.bodySmall,
          onSelected: (_) => ref
              .read(peTodayProvider.notifier)
              .choose(pe == value ? null : value),
        );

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
      ],
    );
  }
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
