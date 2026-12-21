import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:student_overview/data/location/location_service.dart';

/// 假 geolocator 平台：只覆盖定位服务用到的 6 个方法，不碰真实平台通道。
class _FakeGeolocatorPlatform extends GeolocatorPlatform {
  bool serviceEnabled = true;
  LocationPermission permission = LocationPermission.whileInUse;
  LocationPermission requestResult = LocationPermission.whileInUse;
  Object? positionError;
  Duration? positionDelay;
  bool openAppResult = true;
  bool openLocationResult = true;
  Object? openAppError;
  Object? openLocationError;

  int checkCalls = 0;
  int requestCalls = 0;
  int getPositionCalls = 0;
  int openAppCalls = 0;
  int openLocationCalls = 0;
  LocationSettings? lastSettings;

  Position position = Position(
    latitude: 38.914,
    longitude: 121.614,
    timestamp: DateTime(2026, 12, 21, 9),
    accuracy: 12,
    altitude: 0,
    altitudeAccuracy: 0,
    heading: 0,
    headingAccuracy: 0,
    speed: 0,
    speedAccuracy: 0,
  );

  @override
  Future<bool> isLocationServiceEnabled() async => serviceEnabled;

  @override
  Future<LocationPermission> checkPermission() async {
    checkCalls++;
    return permission;
  }

  @override
  Future<LocationPermission> requestPermission() async {
    requestCalls++;
    permission = requestResult;
    return requestResult;
  }

  @override
  Future<Position> getCurrentPosition({
    LocationSettings? locationSettings,
  }) async {
    getPositionCalls++;
    lastSettings = locationSettings;
    final d = positionDelay;
    if (d != null) await Future<void>.delayed(d);
    final e = positionError;
    if (e != null) throw e;
    return position;
  }

  @override
  Future<bool> openAppSettings() async {
    openAppCalls++;
    final e = openAppError;
    if (e != null) throw e;
    return openAppResult;
  }

  @override
  Future<bool> openLocationSettings() async {
    openLocationCalls++;
    final e = openLocationError;
    if (e != null) throw e;
    return openLocationResult;
  }
}

/// GeolocatorLocationService：权限/服务状态/超时/设置跳转的状态映射。
void main() {
  late GeolocatorPlatform original;
  late _FakeGeolocatorPlatform fake;
  late GeolocatorLocationService service;

  setUp(() {
    original = GeolocatorPlatform.instance;
    fake = _FakeGeolocatorPlatform();
    GeolocatorPlatform.instance = fake;
    service = GeolocatorLocationService();
  });

  tearDown(() {
    GeolocatorPlatform.instance = original;
  });

  test('定位服务关闭：返回 serviceDisabled 中文提示，不申请权限、不取坐标', () async {
    fake.serviceEnabled = false;
    final outcome = await service.locate();
    expect(outcome.isSuccess, isFalse);
    expect(outcome.failure, LocationFailureKind.serviceDisabled);
    expect(outcome.message, LocationMessages.serviceDisabled);
    expect(fake.checkCalls, 0);
    expect(fake.requestCalls, 0);
    expect(fake.getPositionCalls, 0);
  });

  test('权限被拒：先 check 再运行时 request；仍被拒 → denied，不取坐标', () async {
    fake.permission = LocationPermission.denied;
    fake.requestResult = LocationPermission.denied;

    final outcome = await service.locate();
    expect(outcome.isSuccess, isFalse);
    expect(outcome.failure, LocationFailureKind.denied);
    expect(outcome.message, LocationMessages.denied);
    expect(fake.checkCalls, 1);
    expect(fake.requestCalls, 1, reason: '运行时申请前台定位权限');
    expect(fake.getPositionCalls, 0);
  });

  test('首次申请即授权 → 取坐标成功；LocationSettings 用 medium + 9s 超时；已授权时不再申请', () async {
    expect(service.timeout, const Duration(seconds: 9));
    fake.permission = LocationPermission.denied;
    fake.requestResult = LocationPermission.whileInUse;

    final first = await service.locate();
    expect(first.isSuccess, isTrue);
    expect(first.latitude, closeTo(38.914, 1e-9));
    expect(first.longitude, closeTo(121.614, 1e-9));
    expect(fake.requestCalls, 1);
    expect(fake.getPositionCalls, 1);
    expect(fake.lastSettings?.accuracy, LocationAccuracy.medium);
    expect(fake.lastSettings?.timeLimit, const Duration(seconds: 9));

    // 已授权（whileInUse）：直接取坐标，不再弹申请。
    fake.permission = LocationPermission.whileInUse;
    final second = await service.locate();
    expect(second.isSuccess, isTrue);
    expect(fake.requestCalls, 1, reason: '已授权不应重复申请');
    expect(fake.getPositionCalls, 2);
  });

  test('永久拒绝：不申请直接 deniedForever；申请后变永久拒绝也映射 deniedForever', () async {
    fake.permission = LocationPermission.deniedForever;
    final direct = await service.locate();
    expect(direct.failure, LocationFailureKind.deniedForever);
    expect(direct.message, LocationMessages.deniedForever);
    expect(fake.requestCalls, 0);

    fake.permission = LocationPermission.denied;
    fake.requestResult = LocationPermission.deniedForever;
    final afterRequest = await service.locate();
    expect(afterRequest.failure, LocationFailureKind.deniedForever);
    expect(afterRequest.message, LocationMessages.deniedForever);
    expect(fake.requestCalls, 1);
  });

  test('取坐标异常：超时/服务被关/权限被拒/其它 → 对应类型与中文提示', () async {
    // 平台自己抛 TimeoutException（LocationSettings.timeLimit 触发）
    fake.positionError = TimeoutException('timeout');
    var outcome = await service.locate();
    expect(outcome.failure, LocationFailureKind.timeout);
    expect(outcome.message, LocationMessages.timeout);

    fake.positionError = const LocationServiceDisabledException();
    outcome = await service.locate();
    expect(outcome.failure, LocationFailureKind.serviceDisabled);
    expect(outcome.message, LocationMessages.serviceDisabled);

    fake.positionError = const PermissionDeniedException('denied');
    outcome = await service.locate();
    expect(outcome.failure, LocationFailureKind.denied);
    expect(outcome.message, LocationMessages.denied);

    fake.positionError = StateError('gps broken');
    outcome = await service.locate();
    expect(outcome.failure, LocationFailureKind.failed);
    expect(outcome.message, LocationMessages.failed);
  });

  test('取坐标卡住：服务侧 9s 超时兜底（注入短超时模拟）→ timeout 中文提示', () async {
    final short = GeolocatorLocationService(
      timeout: const Duration(milliseconds: 20),
    );
    fake.positionDelay = const Duration(milliseconds: 200);
    final outcome = await short.locate();
    expect(outcome.failure, LocationFailureKind.timeout);
    expect(outcome.message, LocationMessages.timeout);
    // 等延迟响应落地，避免测试结束时留下未完成定时器。
    await Future<void>.delayed(const Duration(milliseconds: 250));
  });

  test('openAppSettings / openLocationSettings 透传结果；平台异常返回 false', () async {
    expect(await service.openAppSettings(), isTrue);
    expect(await service.openLocationSettings(), isTrue);
    expect(fake.openAppCalls, 1);
    expect(fake.openLocationCalls, 1);

    fake.openAppResult = false;
    fake.openLocationResult = false;
    expect(await service.openAppSettings(), isFalse);
    expect(await service.openLocationSettings(), isFalse);

    fake.openAppError = StateError('no activity');
    fake.openLocationError = StateError('no activity');
    expect(await service.openAppSettings(), isFalse);
    expect(await service.openLocationSettings(), isFalse);
  });
}
