import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/city_providers.dart';
import '../../app/design_tokens.dart';
import '../../app/icons/unipage_icons.dart';
import '../../app/widgets/app_widgets.dart';
import '../../data/datasources/geo/city_search_result.dart';

/// 打开「搜索城市」对话框。返回用户选中的城市；取消/关闭返回 null（不写库）。
Future<CitySearchResult?> showCitySearchDialog(BuildContext context) {
  return showDialog<CitySearchResult>(
    context: context,
    builder: (_) => const CitySearchDialog(),
  );
}

/// 城市名搜索对话框：只搜城市名（中文/拼音），不填经纬度。
///
/// 结果列表显示「城市名」+「省份 · 国家」，同名城市靠省份/国家区分；
/// 空输入、无结果、网络失败都给中文提示，且失败/取消不写库。
///
/// R28 2B：Mochi 皮肤（主题化对话框 + 28dp 图标块 + UnipageIcons + 暗色 token）；
/// 既有 Key、中文提示与按钮文案全部保留。
class CitySearchDialog extends ConsumerStatefulWidget {
  const CitySearchDialog({super.key});

  @override
  ConsumerState<CitySearchDialog> createState() => _CitySearchDialogState();
}

class _CitySearchDialogState extends ConsumerState<CitySearchDialog> {
  final _queryCtrl = TextEditingController();
  List<CitySearchResult> _results = const [];
  String? _error;
  bool _searched = false;
  bool _loading = false;

  @override
  void dispose() {
    _queryCtrl.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    if (_loading) return;
    final query = _queryCtrl.text.trim();
    setState(() {
      _loading = true;
      _error = null;
      _results = const [];
      _searched = false;
    });
    final outcome = await ref.read(cityServiceProvider).search(query);
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (!outcome.ok) {
        _error = outcome.message ?? kGeocodingFailureMessage;
        _results = const [];
        _searched = false;
      } else {
        _results = outcome.results;
        _searched = true;
      }
    });
  }

  void _pick(CitySearchResult result) {
    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mochi = AppThemeTokens.of(context).mochi;
    return AlertDialog(
      key: const ValueKey('city-search-dialog'),
      title: Row(
        children: [
          const MochiIconBlock(
            icon: UnipageIcons.search,
            tone: MochiIconTone.blue,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '搜索城市',
              style: theme.textTheme.titleLarge?.copyWith(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: mochi.ink,
              ),
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                key: const ValueKey('city-search-input'),
                controller: _queryCtrl,
                autofocus: true,
                textInputAction: TextInputAction.search,
                decoration: const InputDecoration(
                  hintText: '输入城市名（中文或拼音）',
                  prefixIcon: Icon(UnipageIcons.search, size: 20),
                  isDense: true,
                ),
                onSubmitted: (_) => _search(),
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '只搜城市名，不填经纬度。',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 11,
                        color: mochi.ink2,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  FilledButton(
                    key: const ValueKey('city-search-submit'),
                    onPressed: _loading ? null : _search,
                    child: Text(_loading ? '搜索中…' : '搜索'),
                  ),
                ],
              ),
              if (_loading) ...[
                const SizedBox(height: AppSpacing.lg),
                const Center(
                  child: SizedBox(
                    key: ValueKey('city-search-loading'),
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: AppSpacing.md),
                _inlineNotice(
                  key: const ValueKey('city-search-error'),
                  icon: UnipageIcons.warning,
                  message: _error!,
                  color: theme.colorScheme.error,
                ),
              ],
              if (_searched && _results.isEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                _inlineNotice(
                  key: const ValueKey('city-search-empty'),
                  icon: UnipageIcons.search,
                  message: '没有找到这个城市，换个城市名试试',
                  color: mochi.ink2,
                ),
              ],
              if (_results.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.sm),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 280),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var i = 0; i < _results.length; i++) ...[
                          if (i > 0)
                            Divider(
                              height: 1,
                              thickness: 1,
                              color: mochi.divider,
                            ),
                          _resultTile(i, _results[i]),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          key: const ValueKey('city-search-close'),
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('关闭'),
        ),
      ],
    );
  }

  /// 行内空态/错误提示：软底小条 + 语义图标；Key 与文案 `Text` 原样保留。
  Widget _inlineNotice({
    required Key key,
    required IconData icon,
    required String message,
    required Color color,
  }) {
    final theme = Theme.of(context);
    final mochi = AppThemeTokens.of(context).mochi;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: mochi.card2,
        borderRadius: AppThemeTokens.of(context).radii.mdAll,
      ),
      child: Row(
        children: [
          Icon(icon, size: AppSizes.iconSm, color: color),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              key: key,
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: 11,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _resultTile(int index, CitySearchResult result) {
    final theme = Theme.of(context);
    final mochi = AppThemeTokens.of(context).mochi;
    final area = result.admArea;
    return ListTile(
      key: ValueKey('city-search-result-$index'),
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      leading: const MochiIconBlock(
        icon: UnipageIcons.building,
        tone: MochiIconTone.blueSoft,
      ),
      title: Text(
        result.name,
        style: theme.textTheme.titleSmall?.copyWith(
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
          color: mochi.ink,
        ),
      ),
      subtitle: area.isEmpty
          ? null
          : Text(
              area,
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: 11,
                color: mochi.ink2,
              ),
            ),
      trailing: Icon(
        UnipageIcons.chevronRight,
        size: 16,
        color: mochi.ink3,
      ),
      onTap: () => _pick(result),
    );
  }
}
