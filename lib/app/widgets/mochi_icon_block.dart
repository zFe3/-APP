import 'package:material_ui/material_ui.dart';

import '../design_tokens.dart';

/// Mochi 彩色图标块色调：6 个实心色（白图标）+ 6 个软色（语义色图标）。
///
/// 实心色块上的白图标对比度均 ≥ 3.0:1（橙块用可访问的 `#D97706`，不是
/// `#F2994A`；见 `design_tokens_test` / `mochi_tokens_test`）。
enum MochiIconTone {
  blue,
  orange,
  green,
  purple,
  red,
  slate,
  blueSoft,
  orangeSoft,
  greenSoft,
  purpleSoft,
  redSoft,
  slateSoft,
}

/// Mochi 图标块：默认 28dp / 圆角 6.25dp / 白图标 16dp；`size: 48` 时是
/// 软色 hero 块（圆角 16dp / 图标 27dp，如天气图标、空态图标）。
///
/// 页面里所有「彩色小方块 + 图标」都用它，避免各页写一套尺寸/圆角。
class MochiIconBlock extends StatelessWidget {
  const MochiIconBlock({
    super.key,
    required this.icon,
    this.tone = MochiIconTone.blue,
    this.size = AppSizes.iconBlock,
    this.iconSize,
    this.radius,
    this.semanticLabel,
  });

  final IconData icon;
  final MochiIconTone tone;
  final double size;
  final double? iconSize;
  final double? radius;

  /// 给读屏的语义标签；纯装饰图标不传。
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);
    final mochi = tokens.mochi;
    final (bg, fg) = switch (tone) {
      MochiIconTone.blue => (mochi.iconBlue, mochi.onIconBlock),
      MochiIconTone.orange => (mochi.iconOrange, mochi.onIconBlock),
      MochiIconTone.green => (mochi.iconGreen, mochi.onIconBlock),
      MochiIconTone.purple => (mochi.iconPurple, mochi.onIconBlock),
      MochiIconTone.red => (mochi.iconRed, mochi.onIconBlock),
      MochiIconTone.slate => (mochi.iconSlate, mochi.onIconBlock),
      MochiIconTone.blueSoft => (mochi.blueSoft, tokens.semantic.info),
      MochiIconTone.orangeSoft => (mochi.orangeSoft, tokens.semantic.orangeInk),
      MochiIconTone.greenSoft => (mochi.greenSoft, tokens.semantic.greenInk),
      MochiIconTone.purpleSoft => (mochi.purpleSoft, tokens.semantic.purpleInk),
      MochiIconTone.redSoft => (mochi.redSoft, tokens.semantic.redInk),
      MochiIconTone.slateSoft => (mochi.slateSoft, mochi.ink2),
    };
    final r = radius ?? (size <= AppSizes.iconBlock ? AppSizes.iconBlockRadius : 16);
    final iconSizeResolved = iconSize ??
        (size <= AppSizes.iconBlock
            ? AppSizes.iconBlockIcon
            : (size <= 40 ? 20 : AppSizes.heroIconBlockIcon));
    final block = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(r),
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: iconSizeResolved, color: fg),
    );
    if (semanticLabel == null) {
      return ExcludeSemantics(child: block);
    }
    return Semantics(label: semanticLabel, child: block);
  }
}
