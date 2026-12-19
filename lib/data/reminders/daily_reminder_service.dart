import 'package:flutter/foundation.dart';

import '../../core/constants/enums.dart';
import '../../domain/daily_brief.dart';
import '../../domain/outfit_service.dart';
import '../../domain/reminder_settings.dart';
import '../../domain/reminder_time.dart';
import '../../domain/todo.dart';
import '../../domain/timetable/period_times.dart';
import '../../domain/timetable/week_mask.dart';
import '../../domain/weather_digest.dart';
import '../datasources/weather/weather_clients.dart';
import '../db/app_database.dart';
import '../repositories/outfit_repository.dart';
import '../repositories/schedule_repository.dart';
import '../repositories/todo_repository.dart';
import '../repositories/wardrobe_repository.dart';
import '../repositories/weather_repository.dart';
import '../secure_key_store.dart';
import 'reminder_platform.dart';
import 'reminder_settings_repository.dart';

/// 打开 App 时提醒同步的结果。[needsWeatherRefresh] 为 true 表示缓存停在昨天
/// 或更早，需要重拉天气后再重排通知（冷启动时首页本来就会拉；回到前台时由
/// App 层触发刷新）。
class AppOpenResult {
  const AppOpenResult({
    required this.needsWeatherRefresh,
    this.usedStaleCache = false,
  });

  final bool needsWeatherRefresh;
  final bool usedStaleCache;
}

/// 一次清晨预取的结果（日志与测试用）。
class PrefetchOutcome {
  const PrefetchOutcome({
    required this.disabled,
    required this.stale,
    required this.exact,
    this.weatherStatus,
    this.title,
    this.body,
    this.note,
  });

  final bool disabled;
  final bool stale;
  final bool exact;
  final WeatherLoadStatus? weatherStatus;
  final String? title;
  final String? body;
  final String? note;
}

/// 每日提醒的业务层：**内容在排程时写死，预取只更新内容并重排同一条通知**。
///
/// 关键顺序（也是「准点」的保证）：
/// 1. 通知用 `zonedSchedule` + `exactAllowWhileIdle`（被拒才降级）提前排好，
///    并用 `matchDateTimeComponents: time` 每天重复；内容在调用时就固定。
/// 2. 06:40 的 WorkManager 预取拉天气 → 写缓存 → 算穿搭 → 用新结果重排
///    **同一个通知 id** 的下一次（当天）触发。
/// 3. 如果预取被系统跳过，通知本身已经排好，07:00 仍会按旧内容准点发出；
///    打开 App 时若缓存旧了会重拉并重排。
///
/// 不做的事：后台不改数据库 schema、不保存穿搭反馈、不发第二条通知。
class DailyReminderService {
  DailyReminderService({
    required this.db,
    required this.weatherRepository,
    required this.platform,
    CredentialStore? credentialStore,
    DateTime Function()? clock,
  })  : credentialStore = credentialStore ?? SecureKeyStore(),
        _clock = clock ?? DateTime.now,
        _scheduleRepository = ScheduleRepository(db),
        _wardrobeRepository = WardrobeRepository(db),
        _outfitRepository = OutfitRepository(db),
        _todoRepository = TodoRepository(db),
        _settingsRepository = ReminderSettingsRepository(db),
        _outfitService = const OutfitService();

  final AppDatabase db;
  final WeatherRepository weatherRepository;
  final ReminderPlatform platform;
  final CredentialStore credentialStore;
  final DateTime Function() _clock;

  final ScheduleRepository _scheduleRepository;
  final WardrobeRepository _wardrobeRepository;
  final OutfitRepository _outfitRepository;
  final TodoRepository _todoRepository;
  final ReminderSettingsRepository _settingsRepository;
  final OutfitService _outfitService;

  Future<ReminderSettings> readSettings() => _settingsRepository.read();

  Future<void> saveSettings(ReminderSettings settings) =>
      _settingsRepository.write(settings);

  Future<ReminderPermissionState> permissionState() =>
      platform.permissionState();

  Future<bool> requestNotificationsPermission() =>
      platform.requestNotificationsPermission();

  Future<bool> requestExactAlarmsPermission() =>
      platform.requestExactAlarmsPermission();

  Future<bool> openNotificationSettings() =>
      platform.openNotificationSettings();

  Future<bool> openBatteryOptimizationSettings() =>
      platform.openBatteryOptimizationSettings();

  Future<bool> openAutoStartSettings() => platform.openAutoStartSettings();

  /// 关闭提醒：取消已排的通知与预取任务。
  Future<void> disable() async {
    Object? firstError;
    try {
      await platform.cancelDaily();
    } catch (e) {
      firstError = e;
      _log('cancelDaily failed: $e');
    }
    try {
      await platform.cancelPrefetchWork();
    } catch (e) {
      firstError ??= e;
      _log('cancelPrefetchWork failed: $e');
    }
    if (firstError != null) throw firstError;
  }

  /// 用当前缓存重排下一次通知与预取。
  ///
  /// [forceWorkReschedule]：
  /// - `true`：设置页改时间/重新开启/授权后调用，强制换掉旧周期；
  /// - `false`：App 打开时调用，只补排缺失的任务，不打断已排好的预取。
  Future<void> syncFromCache({bool forceWorkReschedule = true}) async {
    final settings = await readSettings();
    if (!settings.enabled) {
      await disable();
      return;
    }
    final now = _clock();
    final target = nextReminderOccurrence(now, settings.hour, settings.minute);
    final brief = await _composeBrief(
      targetDay: _dateOnly(target),
      now: now,
    );
    final exact = await platform.scheduleDaily(
      when: target,
      title: brief.title,
      body: brief.body,
    );
    final firstRun = nextPrefetchOccurrence(now, settings.hour, settings.minute);
    if (forceWorkReschedule) {
      await platform.replacePrefetchWork(firstRun: firstRun);
    } else {
      await platform.ensurePrefetchWork(firstRun: firstRun);
    }
    _log('syncFromCache target=${target.toIso8601String()} exact=$exact '
        'work=${firstRun.toIso8601String()} title=${brief.title}');
  }

  /// 首页/启动时的天气加载完成后调用：用刚拿到（或刚降级）的天气结果重排通知。
  ///
  /// 这里不发起网络请求；失败时兜底到最新缓存并标注时效。
  Future<void> onWeatherLoaded(WeatherLoadResult result) async {
    try {
      final settings = await readSettings();
      if (!settings.enabled) return;
      final now = _clock();
      final target = nextReminderOccurrence(now, settings.hour, settings.minute);
      final brief = await _composeBrief(
        targetDay: _dateOnly(target),
        now: now,
        weatherOverride: result.hasData ? result : null,
        // 本次取数失败、只能拿旧缓存时，明确标注为旧数据。
        staleOverride: !result.hasData,
      );
      final exact = await platform.scheduleDaily(
        when: target,
        title: brief.title,
        body: brief.body,
      );
      _log('onWeatherLoaded status=${result.status.name} '
          'target=${target.toIso8601String()} exact=$exact title=${brief.title}');
    } catch (e, st) {
      _log('onWeatherLoaded failed: $e\n$st');
    }
  }

  /// 打开 App / 回到前台时同步提醒。
  ///
  /// - 缓存是今天：直接重排（不联网）；
  /// - 缓存停在昨天或更早：补排预取任务；若当前没有待发通知，先用最新旧缓存
  ///   排一条（标注旧数据）；若已有待发通知则保留它——首页马上会重拉天气，
  ///   拉完由 [onWeatherLoaded] 重排，失败时 07:00 仍按旧内容准点发。
  Future<AppOpenResult> onAppOpened() async {
    ReminderSettings settings;
    try {
      settings = await readSettings();
    } catch (e) {
      _log('onAppOpened readSettings failed: $e');
      return const AppOpenResult(needsWeatherRefresh: false);
    }
    if (!settings.enabled) {
      try {
        await disable();
      } catch (e) {
        _log('onAppOpened disable cleanup failed: $e');
      }
      return const AppOpenResult(needsWeatherRefresh: false);
    }

    final now = _clock();
    final today = _dateOnly(now);
    final city = await _defaultCity();
    LatestWeatherCache? cache;
    if (city != null) {
      try {
        cache = await weatherRepository.readLatestCached(city, at: now);
      } catch (e) {
        _log('onAppOpened readLatestCached failed: $e');
      }
    }
    final stale = cache == null || !cache.isForDay(today);

    if (!stale) {
      try {
        await syncFromCache(forceWorkReschedule: false);
      } catch (e, st) {
        _log('onAppOpened syncFromCache failed: $e\n$st');
      }
      return const AppOpenResult(needsWeatherRefresh: false);
    }

    try {
      final firstRun =
          nextPrefetchOccurrence(now, settings.hour, settings.minute);
      await platform.ensurePrefetchWork(firstRun: firstRun);
      final pending = await platform.hasPendingDaily();
      if (pending) {
        _log('onAppOpened cache stale; daily notification already pending — '
            'keep old content until weather refresh');
      } else {
        final target =
            nextReminderOccurrence(now, settings.hour, settings.minute);
        final brief = await _composeBrief(
          targetDay: _dateOnly(target),
          now: now,
          staleOverride: true,
        );
        await platform.scheduleDaily(
          when: target,
          title: brief.title,
          body: brief.body,
        );
        _log('onAppOpened cache stale & no pending; scheduled fallback '
            'target=${target.toIso8601String()} title=${brief.title}');
      }
    } catch (e, st) {
      _log('onAppOpened stale path failed: $e\n$st');
    }
    return const AppOpenResult(needsWeatherRefresh: true, usedStaleCache: true);
  }

  /// 清晨预取：拉天气 → 写现有缓存 → 算穿搭 → 用新结果重排下一次通知。
  ///
  /// 即使取数失败也尽量用旧缓存排程并标注时效；只有设置被关掉才不发。
  Future<PrefetchOutcome> prefetchAndReschedule() async {
    final settings = await readSettings();
    if (!settings.enabled) {
      await disable();
      _log('prefetch skipped: disabled');
      return const PrefetchOutcome(disabled: true, stale: false, exact: false);
    }

    final city = await _defaultCity();
    WeatherLoadResult? loaded;
    String? fetchError;
    if (city != null) {
      QWeatherClient? qweather;
      try {
        WeatherCredentials? credentials;
        try {
          credentials = await credentialStore.read();
        } catch (e) {
          _log('credential read failed (continue with Open-Meteo): $e');
        }
        if (credentials != null) {
          qweather = QWeatherClient(credentials: credentials);
        }
        loaded = await weatherRepository.load(
          city: city,
          qweather: qweather,
          forceRefresh: true,
        );
      } catch (e, st) {
        fetchError = '$e';
        _log('weather refresh threw: $e\n$st');
      } finally {
        qweather?.close();
      }
    }

    WeatherLoadResult? chosen;
    var stale = false;
    if (loaded != null && loaded.hasData) {
      chosen = loaded;
      stale = loaded.status == WeatherLoadStatus.cachedStale;
    } else {
      // 今天没有缓存（或今天缓存也读不出来）：退到最新一条旧缓存，明确标旧。
      if (city != null) {
        try {
          final latest = await weatherRepository.readLatestCached(city);
          if (latest != null && latest.result.hasData) {
            chosen = latest.result;
          }
        } catch (e) {
          _log('fallback readLatestCached failed: $e');
        }
      }
      stale = true;
    }

    final now = _clock();
    // 取数耗时之后才决定目标日：如果已经过了今天的通知时间，这次排的是明天。
    final target = nextReminderOccurrence(now, settings.hour, settings.minute);
    final brief = await _composeBrief(
      targetDay: _dateOnly(target),
      now: now,
      weatherOverride: chosen,
      staleOverride: stale,
    );
    final exact = await platform.scheduleDaily(
      when: target,
      title: brief.title,
      body: brief.body,
    );
    _log('prefetch done weather=${loaded?.status.name ?? 'none'} '
        'stale=$stale exact=$exact target=${target.toIso8601String()} '
        'title=${brief.title}');
    return PrefetchOutcome(
      disabled: false,
      stale: stale,
      exact: exact,
      weatherStatus: loaded?.status,
      title: brief.title,
      body: brief.body,
      note: fetchError,
    );
  }

  /// 当天课程（按目标日过滤周次）、天气、穿搭主方案 → 通知文案。
  Future<DailyBrief> _composeBrief({
    required DateTime targetDay,
    required DateTime now,
    WeatherLoadResult? weatherOverride,
    bool staleOverride = false,
  }) async {
    final allSlots = await _scheduleRepository.all();
    final semester = await _scheduleRepository.semesterInfo();
    final storedPeriods = await _scheduleRepository.periodTimes();
    final periods =
        storedPeriods.isEmpty ? kDefaultPeriodTimes : storedPeriods;

    final semesterStart = parseDateOnly(semester.start);
    final week =
        semesterStart == null ? null : weekNumberFor(targetDay, semesterStart);
    final maxWeek = semester.maxWeek ?? 18;
    final inSemester = semesterStart == null || (week! >= 1 && week <= maxWeek);

    final daySlots = allSlots.where((s) {
      if (!s.enabled || s.weekday != targetDay.weekday) return false;
      if (!inSemester) return false;
      if (week == null) return true;
      return weeksMaskContains(s.weeksMask, week);
    }).toList()
      ..sort((a, b) => a.startMin.compareTo(b.startMin));

    final courses = <DailyCourse>[
      for (final s in daySlots)
        DailyCourse(
          startMin: s.startMin,
          title: s.title,
          location: s.locationText,
          period: periodSpanForSlot(
            fromPeriod: s.fromPeriod,
            toPeriod: s.toPeriod,
            startMin: s.startMin,
            endMin: s.endMin,
            periods: periods,
          ).from,
        ),
    ];

    final city = await _defaultCity();
    WeatherLoadResult? weather =
        weatherOverride?.hasData == true ? weatherOverride : null;
    var stale =
        staleOverride || weather?.status == WeatherLoadStatus.cachedStale;
    if (weather == null && city != null) {
      try {
        final latest = await weatherRepository.readLatestCached(city, at: now);
        if (latest != null && latest.result.hasData) {
          weather = latest.result;
          stale = stale || latest.result.status == WeatherLoadStatus.cachedStale;
        }
      } catch (e) {
        _log('latest cache read failed: $e');
      }
    }

    BriefWeather? briefWeather;
    List<String>? outfitMain;
    if (weather != null && weather.hasData) {
      final merged = weather.weather!;
      final digest = WeatherDigest.from(merged);
      final age = weather.age ??
          (weather.fetchedAt == null ? null : now.difference(weather.fetchedAt!));
      briefWeather = BriefWeather(
        feelsC: merged.feelsUsed,
        windScale: digest.windScale,
        stale: stale,
        age: age,
      );

      // 衣柜为空就不硬给方案；首页也有一张「还不能给出搭配」的引导卡。
      final rows = await _wardrobeRepository.rows();
      if (rows.isNotEmpty) {
        final shoes = await _wardrobeRepository.shoeRows();
        final peVenue =
            inSemester ? peVenueFor(allSlots, targetDay, week: week) : null;
        var bias = 0.0;
        try {
          bias = await _outfitRepository.biasFor(digest.commuteFeels);
        } catch (_) {
          bias = 0;
        }
        final deck = _outfitService.recommendAll(
          digest: digest,
          wardrobe: rows.map(clothingToDomain).toList(),
          shoes: shoes.map(shoeToDomain).toList(),
          activity: peVenue == null ? Activity.lesson : Activity.pe,
          peVenue: peVenue,
          rBias: bias,
          limit: 1,
        );
        if (deck.isNotEmpty) outfitMain = mainOutfitGarments(deck.first);
      }
    }

    // 待办口径与首页「今天」卡一致：截至目标日的逾期 + 当天到期，仅未完成。
    final todoCounts = todoBriefCounts(await _todoRepository.all(), targetDay);

    return buildDailyBrief(
      classes: courses,
      hasSchedule: allSlots.isNotEmpty,
      weather: briefWeather,
      outfitMain: outfitMain,
      todos: DailyTodoBrief(
        count: todoCounts.total,
        overdue: todoCounts.overdue,
      ),
    );
  }

  Future<City?> _defaultCity() async {
    final profile = await (db.select(db.userProfiles)
          ..where((t) => t.id.equals(1)))
        .getSingleOrNull();
    final cityId = profile?.defaultCityId;
    if (cityId == null) return null;
    return (db.select(db.cities)..where((t) => t.id.equals(cityId)))
        .getSingleOrNull();
  }

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  static void _log(String message) => debugPrint('[R11] $message');
}
