import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:student_overview/core/constants/enums.dart';
import 'package:student_overview/data/datasources/weather/hourly_point.dart';
import 'package:student_overview/data/datasources/weather/weather_clients.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/data/reminders/reminder_platform.dart';
import 'package:student_overview/data/repositories/weather_repository.dart';
import 'package:student_overview/data/secure_key_store.dart';
import 'package:student_overview/data/weather_service.dart';
import 'package:student_overview/domain/demo_wardrobe.dart';
import 'package:student_overview/domain/reminder_settings.dart';
import 'package:student_overview/domain/timetable/period_times.dart';
import 'package:student_overview/data/repositories/wardrobe_repository.dart';

/// 内存版提醒平台：记录排程/预取/权限调用，不碰真实平台通道。
class FakeReminderPlatform implements ReminderPlatform {
  FakeReminderPlatform({
    ReminderPermissionState? permissions,
    this.pending = false,
    this.workScheduled = false,
  }) : permissions = permissions ??
            const ReminderPermissionState(
              notificationsEnabled: true,
              exactAlarmsAllowed: true,
              requiresExactAlarmPermission: false,
              androidSdkInt: 29,
            );

  ReminderPermissionState permissions;

  /// 模拟「已有待发通知」。真实插件用 matchDateTimeComponents: time 每天重复，
  /// 所以排过之后这里一直为 true，直到取消。
  bool pending;

  bool workScheduled;

  bool requestNotificationsResult = true;
  bool requestExactResult = true;
  bool openNotificationResult = true;
  bool openBatteryResult = true;
  bool openAutoStartResult = true;
  bool scheduleExact = true;

  final List<String> calls = [];
  final List<ScheduledCall> scheduled = [];
  DateTime? workFirstRun;
  int cancelDailyCalls = 0;
  int cancelWorkCalls = 0;
  int ensureWorkCalls = 0;
  int replaceWorkCalls = 0;

  @override
  Future<void> initializeNotifications() async {
    calls.add('initializeNotifications');
  }

  @override
  Future<void> initializeWorkManager({
    required Function callbackDispatcher,
  }) async {
    calls.add('initializeWorkManager');
  }

  @override
  Future<ReminderPermissionState> permissionState() async {
    calls.add('permissionState');
    return permissions;
  }

  @override
  Future<bool> requestNotificationsPermission() async {
    calls.add('requestNotificationsPermission');
    if (requestNotificationsResult) {
      permissions = permissions.copyWith(notificationsEnabled: true);
    }
    return requestNotificationsResult;
  }

  @override
  Future<bool> requestExactAlarmsPermission() async {
    calls.add('requestExactAlarmsPermission');
    if (requestExactResult) {
      permissions = permissions.copyWith(exactAlarmsAllowed: true);
    }
    return requestExactResult;
  }

  @override
  Future<bool> openNotificationSettings() async {
    calls.add('openNotificationSettings');
    return openNotificationResult;
  }

  @override
  Future<bool> openBatteryOptimizationSettings() async {
    calls.add('openBatteryOptimizationSettings');
    return openBatteryResult;
  }

  @override
  Future<bool> openAutoStartSettings() async {
    calls.add('openAutoStartSettings');
    return openAutoStartResult;
  }

  @override
  Future<bool> scheduleDaily({
    required DateTime when,
    required String title,
    required String body,
  }) async {
    calls.add('scheduleDaily');
    scheduled.add(
      ScheduledCall(
        when: when,
        title: title,
        body: body,
        exact: scheduleExact,
      ),
    );
    pending = true;
    return scheduleExact;
  }

  @override
  Future<void> cancelDaily() async {
    calls.add('cancelDaily');
    cancelDailyCalls++;
    pending = false;
  }

  @override
  Future<bool> hasPendingDaily() async {
    calls.add('hasPendingDaily');
    return pending;
  }

  @override
  Future<void> ensurePrefetchWork({required DateTime firstRun}) async {
    calls.add('ensurePrefetchWork');
    ensureWorkCalls++;
    if (!workScheduled) {
      workScheduled = true;
      workFirstRun = firstRun;
    }
  }

  @override
  Future<void> replacePrefetchWork({required DateTime firstRun}) async {
    calls.add('replacePrefetchWork');
    replaceWorkCalls++;
    workScheduled = true;
    workFirstRun = firstRun;
  }

  @override
  Future<void> cancelPrefetchWork() async {
    calls.add('cancelPrefetchWork');
    cancelWorkCalls++;
    workScheduled = false;
  }

  ScheduledCall get last => scheduled.last;
}

class ScheduledCall {
  const ScheduledCall({
    required this.when,
    required this.title,
    required this.body,
    required this.exact,
  });

  final DateTime when;
  final String title;
  final String body;
  final bool exact;
}

class FakeCredentialStore implements CredentialStore {
  WeatherCredentials? creds;
  int saves = 0;
  int clears = 0;

  @override
  Future<WeatherCredentials?> read() async => creds;

  @override
  Future<void> save(WeatherCredentials credentials) async {
    creds = credentials;
    saves++;
  }

  @override
  Future<void> clear() async {
    creds = null;
    clears++;
  }

  @override
  Future<bool> get hasCredentials async => creds != null;
}

Future<City> seedProfileAndCity(
  AppDatabase db, {
  DateTime? now,
  bool notifyEnabled = true,
  int hour = 7,
  int minute = 0,
}) async {
  final t = now ?? DateTime(2026, 12, 21, 6, 40);
  final cityId = await db.into(db.cities).insert(
        CitiesCompanion.insert(
          name: '大连·凌水',
          latitude: 38.95,
          longitude: 121.58,
          createdAt: t,
        ),
      );
  await db.into(db.userProfiles).insert(
        UserProfilesCompanion.insert(
          id: const Value(1),
          defaultCityId: Value(cityId),
          notifyEnabled: Value(notifyEnabled),
          notifyHour: Value(hour),
          notifyMinute: Value(minute),
          createdAt: t,
          updatedAt: t,
        ),
      );
  return (db.select(db.cities)..where((c) => c.id.equals(cityId))).getSingle();
}

Future<void> seedDemoWardrobe(AppDatabase db) async {
  final repo = WardrobeRepository(db);
  for (final c in demoWardrobe) {
    await repo.addClothing(c);
  }
  for (final s in demoShoes) {
    await repo.addShoe(s);
  }
}

Future<void> seedWeatherSnapshot(
  AppDatabase db,
  City city, {
  required DateTime observedFor,
  required DateTime fetchedAt,
  double tempC = -4,
  double feelsC = -8,
  int windScale = 4,
}) async {
  final day = DateTime(observedFor.year, observedFor.month, observedFor.day);
  final hours = [
    for (var h = 8; h <= 18; h++)
      HourlyPoint(
        localTime: DateTime(day.year, day.month, day.day, h),
        tempC: tempC,
        feelsC: feelsC,
        humidityPct: 50,
        windScale: windScale,
        windSpeedMs: 7.5,
        precipProbPct: 20,
      ),
  ];
  await db.into(db.weatherSnapshots).insert(
        WeatherSnapshotsCompanion.insert(
          cityId: city.id,
          observedFor: day,
          fetchedAt: fetchedAt,
          source: WeatherSource.openMeteo,
          confidence: const Value(Confidence.medium),
          tempMin: Value(tempC - 1),
          tempMax: Value(tempC + 1),
          feelsRef: Value(feelsC),
          feelsUsed: Value(feelsC),
          sourceDelta: const Value(0),
          windScale: Value(windScale),
          precipProb: const Value(20),
          hourlyJson: Value(jsonEncode(hours.map((h) => h.toJson()).toList())),
        ),
      );
}

/// 和风/参考源都用的 Open-Meteo 响应（只含 08–18 点，够算白天聚合与穿搭）。
Map<String, dynamic> openMeteoResponse({
  required DateTime day,
  double tempC = -4,
  double feelsC = -8,
  double windMs = 7.5,
}) {
  String two(int n) => n.toString().padLeft(2, '0');
  final times = [
    for (var h = 8; h <= 18; h++)
      '${day.year}-${two(day.month)}-${two(day.day)}T${two(h)}:00',
  ];
  return {
    'hourly': {
      'time': times,
      'temperature_2m': [for (final _ in times) tempC],
      'apparent_temperature': [for (final _ in times) feelsC],
      'wind_speed_10m': [for (final _ in times) windMs],
      'relative_humidity_2m': [for (final _ in times) 50],
      'precipitation_probability': [for (final _ in times) 20],
    },
  };
}

http.Response openMeteoOk(Map<String, dynamic> body) => http.Response(
      jsonEncode(body),
      200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

WeatherRepository weatherRepositoryFor(
  AppDatabase db, {
  required DateTime Function() clock,
  required http.Client client,
}) =>
    WeatherRepository(
      db: db,
      service: WeatherService(reference: OpenMeteoClient(client: client)),
      clock: clock,
    );

/// 测试用：把「今天」定在周一 2026-12-21，提醒 07:00，预取 06:40。
DateTime mondayMorning({int hour = 6, int minute = 40}) =>
    DateTime(2026, 12, 21, hour, minute);

const ReminderSettings defaultReminder = ReminderSettings(
  enabled: true,
  hour: 7,
  minute: 0,
);

List<PeriodTime> get defaultPeriods => kDefaultPeriodTimes;

/// 常用异常客户端：天气取数失败。
MockClient failingClient() => MockClient((_) async => http.Response('', 500));
