import 'dart:async';

import 'package:geolocator/geolocator.dart';

/// 定位失败/不可用的类型；UI 据此决定弹「去设置」还是只给中文提示。
enum LocationFailureKind {
  /// 用户拒绝本次定位授权。
  denied,

  /// 永久拒绝（系统不再弹授权框，只能去系统设置开）。
  deniedForever,

  /// 系统定位服务关闭。
  serviceDisabled,

  /// 定位超时（无 GPS 信号 / 室内）。
  timeout,

  /// 其它失败（平台异常、无法判断权限等）。
  failed,

  /// 定位成功但写库失败（仅 `CityService` 使用）。
  saveFailed,
}

/// 给用户看的中文文案。集中在数据层，UI 直接展示，避免多处各写一套。
class LocationMessages {
  static const denied = '未授权定位权限：无法使用当前位置。可到系统设置开启定位权限';
  static const deniedForever = '定位权限已被拒绝：无法使用当前位置。可到系统设置开启定位权限';
  static const serviceDisabled = '定位服务未开启：请先打开系统定位，再使用当前位置';
  static const timeout = '定位超时，请到开阔处重试，或手动搜索城市';
  static const failed = '定位失败，请稍后重试，或手动搜索城市';
  static const saveFailed = '已定位，但保存城市失败，请重试';
  static const reverseFallback = '已定位到当前位置（未能识别城市名）';
}

/// 一次定位的结果：成功带坐标；失败带类型与中文提示。
class LocationOutcome {
  const LocationOutcome._({
    this.latitude,
    this.longitude,
    this.failure,
    this.message,
  });

  const LocationOutcome.success({
    required double latitude,
    required double longitude,
  }) : this._(latitude: latitude, longitude: longitude);

  const LocationOutcome.failure(LocationFailureKind failure, String message)
    : this._(failure: failure, message: message);

  final double? latitude;
  final double? longitude;
  final LocationFailureKind? failure;
  final String? message;

  bool get isSuccess =>
      failure == null && latitude != null && longitude != null;
}

/// 定位服务契约。抽成接口后 Widget 测试可注入假实现，不碰真实平台通道。
abstract interface class LocationService {
  /// 检查/申请前台定位权限并取当前位置；不申请后台定位。
  Future<LocationOutcome> locate();

  /// 打开本应用的系统设置页（权限被拒后引导用户手动开启）。
  Future<bool> openAppSettings();

  /// 打开系统定位服务开关页（定位服务关闭时引导）。
  Future<bool> openLocationSettings();
}

/// geolocator 实现：只申请前台定位（`ACCESS_FINE/COARSE_LOCATION`），
/// 不申请后台定位；定位失败一律转成中文提示，不向 UI 抛异常。
class GeolocatorLocationService implements LocationService {
  GeolocatorLocationService({
    this.timeout = const Duration(seconds: 9),
    this.accuracy = LocationAccuracy.medium,
  });

  /// 取当前位置的超时（8–10s 合理区间；室内/无 GPS 时尽快失败给中文提示）。
  final Duration timeout;
  final LocationAccuracy accuracy;

  @override
  Future<LocationOutcome> locate() async {
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        return const LocationOutcome.failure(
          LocationFailureKind.serviceDisabled,
          LocationMessages.serviceDisabled,
        );
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        // 运行时申请：只申请前台定位，不申请后台。
        permission = await Geolocator.requestPermission();
      }
      switch (permission) {
        case LocationPermission.denied:
          return const LocationOutcome.failure(
            LocationFailureKind.denied,
            LocationMessages.denied,
          );
        case LocationPermission.deniedForever:
          return const LocationOutcome.failure(
            LocationFailureKind.deniedForever,
            LocationMessages.deniedForever,
          );
        case LocationPermission.unableToDetermine:
          return const LocationOutcome.failure(
            LocationFailureKind.failed,
            LocationMessages.failed,
          );
        case LocationPermission.whileInUse:
        case LocationPermission.always:
          break;
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: accuracy,
          timeLimit: timeout,
        ),
      ).timeout(timeout);
      return LocationOutcome.success(
        latitude: position.latitude,
        longitude: position.longitude,
      );
    } on TimeoutException {
      return const LocationOutcome.failure(
        LocationFailureKind.timeout,
        LocationMessages.timeout,
      );
    } on LocationServiceDisabledException {
      return const LocationOutcome.failure(
        LocationFailureKind.serviceDisabled,
        LocationMessages.serviceDisabled,
      );
    } on PermissionDeniedException {
      return const LocationOutcome.failure(
        LocationFailureKind.denied,
        LocationMessages.denied,
      );
    } catch (_) {
      return const LocationOutcome.failure(
        LocationFailureKind.failed,
        LocationMessages.failed,
      );
    }
  }

  @override
  Future<bool> openAppSettings() async {
    try {
      return await Geolocator.openAppSettings();
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> openLocationSettings() async {
    try {
      return await Geolocator.openLocationSettings();
    } catch (_) {
      return false;
    }
  }
}
