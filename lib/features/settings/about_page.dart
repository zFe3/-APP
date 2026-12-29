import 'package:material_ui/material_ui.dart';

import '../../app/design_tokens.dart';
import '../../app/icons/unipage_icons.dart';
import '../../app/widgets/app_widgets.dart';
import '../help/help_content.dart';

/// 应用版本名（W5 升版本时由 lead 同步；设置副标题、关于行与关于页共用）。
///
/// 与 `pubspec.yaml` 的 `versionName` 保持同值；`versionCode` 不进 UI。
const String kAppVersionName = '0.5.0';

/// 关于 Unipage：品牌、版本、隐私说明、图标自绘声明与第三方开源说明。
///
/// 二级页：`AppPageAppBar` 提供「返回 + ?」；`?` 打开设置页帮助。内容全部是
/// 离线静态文案，不引依赖、不发网络请求。
class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mochi = AppThemeTokens.of(context).mochi;
    return Scaffold(
      appBar: AppPageAppBar(
        title: const Text('关于 Unipage'),
        helpPage: HelpPage.settings,
      ),
      body: SingleChildScrollView(
        key: const ValueKey('about-page'),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.md,
          AppSpacing.page,
          32,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MochiGroupCard(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const MochiIconBlock(
                    icon: UnipageIcons.hanger,
                    tone: MochiIconTone.blue,
                    size: AppSizes.heroIconBlock,
                    semanticLabel: 'Unipage 图标',
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Unipage',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: mochi.ink,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '学生每日总览',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: mochi.ink2,
                          ),
                        ),
                        const SizedBox(height: 6),
                        AppBadge(
                          label: 'v$kAppVersionName',
                          tone: AppBadgeTone.info,
                          labelKey: const ValueKey('about-version'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            _AboutCard(
              title: '隐私与数据',
              icon: UnipageIcons.lock,
              tone: MochiIconTone.blue,
              paragraphs: const [
                '数据只保存在本机；天气来自 Open-Meteo 与和风天气；无需登录、不上传。',
                '姓名、学号只在本机解析，不进数据库、不进日志、不上传。',
              ],
            ),
            _AboutCard(
              title: '使用贴士',
              icon: UnipageIcons.lightbulb,
              tone: MochiIconTone.orange,
              paragraphs: const [
                '课表：底栏「课表」Tab → 右上角「导入课表」；学期设置也在课表顶栏。',
                '专注：底栏「待办」Tab 顶部小条点「开始」。',
              ],
            ),
            _AboutCard(
              title: '图标',
              icon: UnipageIcons.sparkle,
              tone: MochiIconTone.purple,
              paragraphs: const [
                'Unipage Icons 为自绘原创图标（85 枚，1.75px 圆头线宽），随应用本地打包，不依赖第三方图标库。',
              ],
            ),
            _AboutCard(
              title: '第三方与开源',
              icon: UnipageIcons.info,
              tone: MochiIconTone.slate,
              paragraphs: const [
                '本应用使用 Flutter 构建；数据存储使用 Drift，状态管理使用 Riverpod；天气数据来自 Open-Meteo 与和风天气；课表截图识别使用 PaddleOCR（端侧离线）；教务 PDF 解析使用 PDFBox。',
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// 关于页的一节：分组标题（带图标块）+ 26dp 卡片 + 若干段说明。
class _AboutCard extends StatelessWidget {
  const _AboutCard({
    required this.title,
    required this.icon,
    required this.tone,
    required this.paragraphs,
  });

  final String title;
  final IconData icon;
  final MochiIconTone tone;
  final List<String> paragraphs;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mochi = AppThemeTokens.of(context).mochi;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: title,
          leading: MochiIconBlock(icon: icon, tone: tone),
          padding: const EdgeInsets.only(
            top: AppSpacing.xl,
            bottom: AppSpacing.sm,
          ),
        ),
        MochiGroupCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < paragraphs.length; i++) ...[
                if (i > 0) const SizedBox(height: AppSpacing.sm),
                Text(
                  paragraphs[i],
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 12,
                    color: mochi.ink2,
                    height: 1.55,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
