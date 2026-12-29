import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/city_providers.dart';
import '../../app/icons/unipage_icons.dart';
import '../../app/widgets/app_widgets.dart';
import '../../data/location/location_service.dart';

/// 定位失败的共享中文处理（设置页「使用当前位置」与首启页共用）。
///
/// - 权限被拒/永久拒绝：弹 [showCityLocationPermissionDialog] 引导去系统设置；
/// - 定位服务关闭：弹 [showCityLocationSettingsDialog] 引导去打开定位；
/// - 其余（超时/失败/保存失败）：走 [snack]（设置页传自己的 `_snack`，首启页
///   不传则用 [AppSnackBar]），文案用结果里的中文提示原句。
///
/// 失败一律不写库，由调用方保证。
Future<void> handleLocationFailure(
  BuildContext context,
  WidgetRef ref, {
  required LocationFailureKind? failure,
  required String message,
  void Function(String message)? snack,
}) async {
  switch (failure) {
    case LocationFailureKind.denied:
    case LocationFailureKind.deniedForever:
      await showCityLocationPermissionDialog(context, ref, message);
    case LocationFailureKind.serviceDisabled:
      await showCityLocationSettingsDialog(context, ref, message);
    default:
      final text = message.isEmpty ? LocationMessages.failed : message;
      if (snack != null) {
        snack(text);
      } else if (context.mounted) {
        AppSnackBar.show(context, text);
      }
  }
}

/// 权限被拒/永久拒绝：中文说明 + 引导去系统设置开定位权限。
///
/// 行为/Key/文案与 R20 设置页内联版本一致；设置页与首启页共用。
Future<void> showCityLocationPermissionDialog(
  BuildContext context,
  WidgetRef ref,
  String message,
) async {
  final go = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      key: const ValueKey('city-location-denied-dialog'),
      icon: const MochiIconBlock(
        icon: UnipageIcons.locate,
        tone: MochiIconTone.blue,
      ),
      title: const Text('无法使用当前位置'),
      content: Text(message.isEmpty ? LocationMessages.denied : message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('取消'),
        ),
        FilledButton(
          key: const ValueKey('city-open-app-settings'),
          onPressed: () => Navigator.of(ctx).pop(true),
          child: const Text('去设置'),
        ),
      ],
    ),
  );
  if (go != true || !context.mounted) return;
  final ok = await ref.read(locationServiceProvider).openAppSettings();
  if (!context.mounted) return;
  if (!ok) {
    AppSnackBar.show(context, '没能打开系统设置，请到系统设置里手动开启定位权限');
  }
}

/// 定位服务关闭：中文说明 + 引导去打开系统定位。
///
/// 行为/Key/文案与 R20 设置页内联版本一致；设置页与首启页共用。
Future<void> showCityLocationSettingsDialog(
  BuildContext context,
  WidgetRef ref,
  String message,
) async {
  final go = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      key: const ValueKey('city-location-settings-off-dialog'),
      icon: const MochiIconBlock(
        icon: UnipageIcons.warning,
        tone: MochiIconTone.orange,
      ),
      title: const Text('定位服务未开启'),
      content: Text(
        message.isEmpty ? LocationMessages.serviceDisabled : message,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('取消'),
        ),
        FilledButton(
          key: const ValueKey('city-open-location-settings'),
          onPressed: () => Navigator.of(ctx).pop(true),
          child: const Text('去开启'),
        ),
      ],
    ),
  );
  if (go != true || !context.mounted) return;
  final ok = await ref.read(locationServiceProvider).openLocationSettings();
  if (!context.mounted) return;
  if (!ok) {
    AppSnackBar.show(context, '没能打开定位设置，请到系统设置里手动打开定位');
  }
}
