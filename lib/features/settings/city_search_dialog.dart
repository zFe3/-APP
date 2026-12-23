import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../app/icons/phosphor_icons.dart';

import '../../app/city_providers.dart';
import '../../app/design_tokens.dart';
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
    return AlertDialog(
      key: const ValueKey('city-search-dialog'),
      title: const Text('搜索城市'),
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
                  prefixIcon: Icon(PhosphorRegular.magnifyingGlass, size: 20),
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
                      style: theme.textTheme.bodySmall,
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
                  icon: PhosphorRegular.warningCircle,
                  message: _error!,
                  color: theme.colorScheme.error,
                ),
              ],
              if (_searched && _results.isEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                _inlineNotice(
                  key: const ValueKey('city-search-empty'),
                  icon: PhosphorRegular.magnifyingGlass,
                  message: '没有找到这个城市，换个城市名试试',
                  color: theme.colorScheme.onSurfaceVariant,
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
                          if (i > 0) const Divider(height: 1),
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

  /// 行内空态/错误提示：太阳底小条 + 语义图标；Key 与文案 `Text` 原样保留。
  Widget _inlineNotice({
    required Key key,
    required IconData icon,
    required String message,
    required Color color,
  }) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.sunkenOf(context),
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
              style: theme.textTheme.bodySmall?.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }

  Widget _resultTile(int index, CitySearchResult result) {
    final theme = Theme.of(context);
    final area = result.admArea;
    return ListTile(
      key: ValueKey('city-search-result-$index'),
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: Container(
        width: 32,
        height: 32,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.sunkenOf(context),
          borderRadius: AppThemeTokens.of(context).radii.smAll,
        ),
        child: Icon(
          PhosphorRegular.buildings,
          size: 18,
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
      title: Text(result.name),
      subtitle: area.isEmpty ? null : Text(area),
      trailing: const Icon(PhosphorRegular.caretRight, size: 18),
      onTap: () => _pick(result),
    );
  }
}
