import 'package:material_ui/material_ui.dart';

import '../design_tokens.dart';

/// Mochi 分段控件：轨道底 `#EEF1F6`（暗 `#2C2C2E`），选中段为白/深胶囊
/// （`segOn`），无描边无阴影；**视觉轨道 36dp，交互热区 48dp**。
///
/// 用于「今天 | 周」「有点冷 | 正好 | 有点热」等。每一段可挂 [itemKeys]
/// （如 R26 反馈键 `outfit-feedback-*`、`home-agenda-tab-*`）供测试/语义定位。
class MochiSegmented extends StatelessWidget {
  const MochiSegmented({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onChanged,
    this.itemKeys,
    this.height = 48,
    this.trackHeight = 36,
    this.semanticsLabels,
    this.enabled = true,
  });

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  /// 与 [labels] 等长的 Key 列表（可空项）；挂在每段的可点区域上。
  final List<Key?>? itemKeys;

  /// 总交互高度（默认 48dp，满足热区 ≥ 48dp）。
  final double height;

  /// 视觉轨道高度（默认 36dp；同心选中胶囊 = 轨道 − 6）。
  final double trackHeight;

  /// 读屏标签（默认用 label 文本）。
  final List<String>? semanticsLabels;

  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mochi = AppThemeTokens.of(context).mochi;
    final pillHeight = trackHeight - 6;
    final inset = (height - trackHeight) / 2;
    return SizedBox(
      height: height,
      child: Stack(
        children: [
          Positioned(
            left: 0,
            right: 0,
            top: inset,
            bottom: inset,
            child: Container(
              decoration: BoxDecoration(
                color: mochi.track,
                borderRadius: BorderRadius.circular(trackHeight / 2),
              ),
            ),
          ),
          Row(
            children: [
              for (var i = 0; i < labels.length; i++)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: i == selectedIndex,
                    enabled: enabled,
                    label: semanticsLabels != null && i < semanticsLabels!.length
                        ? semanticsLabels![i]
                        : labels[i],
                    child: InkWell(
                      key: itemKeys != null && i < itemKeys!.length
                          ? itemKeys![i]
                          : null,
                      borderRadius: BorderRadius.circular(trackHeight / 2),
                      onTap: enabled ? () => onChanged(i) : null,
                      child: Center(
                        child: AnimatedContainer(
                          duration: AppMotion.fade(context, AppMotion.base),
                          height: pillHeight,
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          decoration: BoxDecoration(
                            color: i == selectedIndex
                                ? mochi.segOn
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(pillHeight / 2),
                          ),
                          child: Text(
                            labels[i],
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontSize: 11.5,
                              fontWeight: i == selectedIndex
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                              color: enabled
                                  ? (i == selectedIndex
                                      ? mochi.ink
                                      : mochi.ink2)
                                  : mochi.ink3,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
