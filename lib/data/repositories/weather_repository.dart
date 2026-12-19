import 'dart:convert';

import 'package:drift/drift.dart';

import '../../core/constants/enums.dart';
import '../../domain/weather_merger.dart';
import '../datasources/weather/hourly_point.dart';
import '../datasources/weather/weather_clients.dart';
import '../datasources/weather/weather_exception.dart';
import '../db/app_database.dart';
import '../weather_service.dart';

/// 天气加载的最终状态。**这是数据层与 UI 之间的契约**：
/// UI 只需对五种状态各画一种样子，不需要知道和风、闸门这些内部概念。
enum WeatherLoadStatus {
  /// 本次真的取到了新数据
  fresh,

  /// 用了缓存，且缓存仍在有效期内
  cachedFresh,

  /// 用了缓存，但已过期（仍可用，需提示时效）
  cachedStale,

  /// 今天接口配额用完，且没有缓存可用
  quotaExhausted,

  /// 取数失败且没有缓存
  failed,
}

class WeatherLoadResult {
  const WeatherLoadResult({
    required this.status,
    this.weather,
    this.fetchedAt,
    this.age,
    this.userMessage,
    this.accuracyReduced = false,
  });

  final WeatherLoadStatus status;

  /// 只有 [WeatherLoadStatus.failed] / [quotaExhausted] 且无缓存时才为 null
  final MergedWeather? weather;
  final DateTime? fetchedAt;

  /// 缓存已存在多久
  final Duration? age;

  /// 给用户看的一句话（失败原因或降级说明）
  final String? userMessage;

  /// 是否处于"精度可能降低"的状态（单源或降级）
  final bool accuracyReduced;

  bool get hasData => weather != null;

  /// UI 角标文案
  String get badge => switch (status) {
        WeatherLoadStatus.fresh => '',
        WeatherLoadStatus.cachedFresh => '缓存 · ${_ageText(age)}前',
        WeatherLoadStatus.cachedStale => '数据较旧 · ${_ageText(age)}前',
        WeatherLoadStatus.quotaExhausted => '今日查询次数已用完',
        WeatherLoadStatus.failed => '天气获取失败',
      };

  static String _ageText(Duration? d) {
    if (d == null) return '未知';
    if (d.inMinutes < 60) return '${d.inMinutes} 分钟';
    return '${d.inHours} 小时';
  }
}

/// 最新一条天气缓存（不限于今天），用于通知兜底与「缓存是不是昨天」判断。
class LatestWeatherCache {
  const LatestWeatherCache({
    required this.result,
    required this.observedFor,
    required this.fetchedAt,
  });

  final WeatherLoadResult result;
  final DateTime observedFor;
  final DateTime fetchedAt;

  /// 是否就是 [day] 当天取到、且为当天预报的缓存。
  bool isForDay(DateTime day) =>
      _sameDate(observedFor, day) && _sameDate(fetchedAt, day);

  static bool _sameDate(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

/// 天气仓储：取数 → 缓存 → 配额 → 状态。
///
/// 三条硬规则：
/// 1. **取数失败不能变成"没有结果"**——有缓存就返回缓存并标记过期。
/// 2. **配额计数必须落库**，否则进程被杀就清零，额度会被刷光。
/// 3. **缓存新鲜度同时看 TTL 和日期**——昨天的数据今天不算新鲜。
class WeatherRepository {
  WeatherRepository({
    required this.db,
    required this.service,
    this.ttl = const Duration(hours: 6),
    this.qweatherDailyLimit = 40,
    this.referenceDailyLimit = 100,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final AppDatabase db;
  final WeatherService service;
  final Duration ttl;

  /// 和风免费额度按控制台当前政策为准，这里只是保险丝
  final int qweatherDailyLimit;

  /// Open-Meteo 无 Key，额度很宽，但同样要防"每次 rebuild 都请求"
  final int referenceDailyLimit;

  final DateTime Function() _clock;

  Future<WeatherLoadResult> load({
    required City city,
    QWeatherClient? qweather,
    bool forceRefresh = false,
  }) async {
    final now = _clock();
    final today = DateTime(now.year, now.month, now.day);
    final cached = await _readSnapshot(city.id, today);

    // 1. 缓存新鲜：不打扰接口
    if (!forceRefresh &&
        cached != null &&
        now.difference(cached.fetchedAt) < ttl) {
      return _fromCache(WeatherLoadStatus.cachedFresh, cached, now);
    }

    // 2. 配额闸门：超了就不再打接口，有缓存就给缓存
    final qwLimited = qweather != null && !await _hasQuota(today, 'qweather');
    final refLimited = !await _hasQuota(today, 'openMeteo');
    if (qwLimited || refLimited) {
      final why = qwLimited ? '今日和风查询次数已用完' : '今日天气查询次数已用完';
      if (cached != null) {
        return _fromCache(
          WeatherLoadStatus.cachedStale,
          cached,
          now,
          message: '$why，显示 ${WeatherLoadResult._ageText(now.difference(cached.fetchedAt))}前的数据',
        );
      }
      return WeatherLoadResult(
        status: WeatherLoadStatus.quotaExhausted,
        userMessage: '$why，明天自动恢复',
      );
    }

    // 3. 真正取数
    try {
      final merged = await service.load(
        latitude: city.latitude,
        longitude: city.longitude,
        qweather: qweather,
      );
      await _recordCall(today, 'openMeteo');
      if (qweather != null) await _recordCall(today, 'qweather');
      await _save(city, today, merged, now);

      return WeatherLoadResult(
        status: WeatherLoadStatus.fresh,
        weather: merged,
        fetchedAt: now,
        age: Duration.zero,
        accuracyReduced: merged.mode != WeatherSourceMode.dual,
        // 双源正常时不解释——"两源气温差 1.3℃，取均值"是内部诊断，
        // 对用户无意义；角标已经说明"双源校验"了。
        userMessage: merged.mode == WeatherSourceMode.dual
            ? null
            : (merged.notes.isEmpty ? '当前为单源数据，气温精度可能降低' : merged.notes.first),
      );
    } on WeatherException catch (e) {
      if (cached != null) {
        return _fromCache(
          WeatherLoadStatus.cachedStale,
          cached,
          now,
          message: '${e.userMessage}，显示 ${WeatherLoadResult._ageText(now.difference(cached.fetchedAt))}前的数据',
        );
      }
      return WeatherLoadResult(
        status: WeatherLoadStatus.failed,
        userMessage: e.userMessage,
      );
    }
  }

  /// 读取最新一条缓存（不管是不是今天），**不发起网络请求**。
  ///
  /// 给通知内容与「打开 App 时缓存是否还是昨天」的兜底用：
  /// - 今天且未过 TTL → `cachedFresh`；
  /// - 今天但过了 TTL，或缓存停在昨天/更早 → `cachedStale`，并带年龄；
  /// - 没有任何缓存 → null。
  Future<LatestWeatherCache?> readLatestCached(
    City city, {
    DateTime? at,
  }) async {
    final rows = await (db.select(db.weatherSnapshots)
          ..where((t) => t.cityId.equals(city.id))
          ..orderBy([(t) => OrderingTerm.desc(t.fetchedAt)])
          ..limit(1))
        .get();
    if (rows.isEmpty) return null;
    final row = rows.single;
    final cached = _snapshotFromRow(row);
    if (cached == null) return null;

    final now = at ?? _clock();
    final observed = DateTime(
      row.observedFor.year,
      row.observedFor.month,
      row.observedFor.day,
    );
    final today = DateTime(now.year, now.month, now.day);
    final isToday = observed == today;
    final fresh = isToday && now.difference(cached.fetchedAt) < ttl;
    final status =
        fresh ? WeatherLoadStatus.cachedFresh : WeatherLoadStatus.cachedStale;
    final age = now.difference(cached.fetchedAt);
    final result = _fromCache(
      status,
      cached,
      now,
      message: status == WeatherLoadStatus.cachedFresh
          ? null
          : (isToday
              ? '数据来自本地缓存'
              : '数据来自本地缓存（${WeatherLoadResult._ageText(age)}前）'),
    );
    return LatestWeatherCache(
      result: result,
      observedFor: observed,
      fetchedAt: cached.fetchedAt,
    );
  }

  /// 让今天的缓存失效（用户在设置里改了 Key 或城市后必须重新取数，
  /// 否则 TTL 内会继续返回旧数据，用户会觉得"改了没生效"）。
  Future<void> invalidateCache(int cityId, DateTime day) async {
    final d = DateTime(day.year, day.month, day.day);
    await (db.delete(db.weatherSnapshots)
          ..where((t) => t.cityId.equals(cityId) & t.observedFor.equals(d)))
        .go();
  }

  WeatherLoadResult _fromCache(
    WeatherLoadStatus status,
    _CachedSnapshot cached,
    DateTime now, {
    String? message,
  }) =>
      WeatherLoadResult(
        status: status,
        weather: cached.weather,
        fetchedAt: cached.fetchedAt,
        age: now.difference(cached.fetchedAt),
        accuracyReduced: cached.weather.mode != WeatherSourceMode.dual,
        // 新鲜缓存属于正常状态，不该弹提示；只有"旧数据"才需要解释
        userMessage: message ??
            (status == WeatherLoadStatus.cachedStale ? '数据来自本地缓存' : null),
      );

  Future<_CachedSnapshot?> _readSnapshot(int cityId, DateTime day) async {
    final rows = await (db.select(db.weatherSnapshots)
          ..where((t) =>
              t.cityId.equals(cityId) & t.observedFor.equals(day))
          ..orderBy([(t) => OrderingTerm.desc(t.fetchedAt)])
          ..limit(1))
        .get();
    if (rows.isEmpty) return null;
    return _snapshotFromRow(rows.single);
  }

  /// 行 → 内存快照。缓存行损坏（JSON 缺失/为空）时返回 null，让调用方当无缓存处理。
  _CachedSnapshot? _snapshotFromRow(WeatherSnapshot row) {
    final raw = row.hourlyJson;
    if (raw == null) return null;
    try {
      final hours = (jsonDecode(raw) as List)
          .cast<Map<String, dynamic>>()
          .map(HourlyPoint.fromJson)
          .toList();
      if (hours.isEmpty) return null;

      final weather = MergedWeather(
        hours: hours,
        feelsUsed: row.feelsUsed ?? 0,
        feelsRef: row.feelsRef,
        feelsQw: row.feelsQw,
        sourceDelta: row.sourceDelta ?? 0,
        tempDelta: (row.feelsRef != null && row.feelsQw != null)
            ? (row.feelsRef! - row.feelsQw!).abs()
            : 0,
        confidence: row.confidence,
        mode: _modeOf(row.source),
        notes: const [],
      );
      return _CachedSnapshot(weather: weather, fetchedAt: row.fetchedAt);
    } catch (_) {
      return null;
    }
  }

  /// 同一天只保留一条：先删后插，避免多来源/多模式堆成多行。
  Future<void> _save(
    City city,
    DateTime day,
    MergedWeather merged,
    DateTime now,
  ) async {
    final temps = merged.hours.map((h) => h.tempC);
    await db.transaction(() async {
      await (db.delete(db.weatherSnapshots)
            ..where((t) =>
                t.cityId.equals(city.id) & t.observedFor.equals(day)))
          .go();
      await db.into(db.weatherSnapshots).insert(
            WeatherSnapshotsCompanion.insert(
              cityId: city.id,
              observedFor: day,
              fetchedAt: now,
              source: _sourceOf(merged.mode),
              confidence: Value(merged.confidence),
              tempMin: Value(temps.isEmpty ? null : temps.reduce((a, b) => a < b ? a : b)),
              tempMax: Value(temps.isEmpty ? null : temps.reduce((a, b) => a > b ? a : b)),
              feelsRef: Value(merged.feelsRef),
              feelsQw: Value(merged.feelsQw),
              feelsUsed: Value(merged.feelsUsed),
              sourceDelta: Value(merged.sourceDelta),
              windScale: Value(merged.hours.isEmpty ? null : merged.hours.first.windScale),
              precipProb: Value(merged.hours.isEmpty ? null : merged.hours.first.precipProbPct),
              hourlyJson: Value(jsonEncode(merged.hours.map((h) => h.toJson()).toList())),
              isStale: const Value(false),
            ),
          );
    });
  }

  static WeatherSource _sourceOf(WeatherSourceMode mode) => switch (mode) {
        WeatherSourceMode.dual => WeatherSource.merged,
        WeatherSourceMode.singleOpenMeteo => WeatherSource.openMeteo,
        WeatherSourceMode.singleQWeather => WeatherSource.qweather,
      };

  static WeatherSourceMode _modeOf(WeatherSource source) => switch (source) {
        WeatherSource.merged => WeatherSourceMode.dual,
        WeatherSource.qweather => WeatherSourceMode.singleQWeather,
        _ => WeatherSourceMode.singleOpenMeteo,
      };

  Future<bool> _hasQuota(DateTime day, String source) async {
    final row = await (db.select(db.apiUsages)
          ..where((t) => t.day.equals(_dayKey(day)) & t.source.equals(source)))
        .getSingleOrNull();
    final used = row?.calls ?? 0;
    final limit = source == 'qweather' ? qweatherDailyLimit : referenceDailyLimit;
    return used < limit;
  }

  Future<void> _recordCall(DateTime day, String source) async {
    final key = _dayKey(day);
    await db.transaction(() async {
      final row = await (db.select(db.apiUsages)
            ..where((t) => t.day.equals(key) & t.source.equals(source)))
          .getSingleOrNull();
      if (row == null) {
        await db.into(db.apiUsages).insert(
              ApiUsagesCompanion.insert(
                day: key,
                source: source,
                calls: const Value(1),
                updatedAt: _clock(),
              ),
            );
      } else {
        await (db.update(db.apiUsages)
              ..where((t) => t.day.equals(key) & t.source.equals(source)))
            .write(ApiUsagesCompanion(
          calls: Value(row.calls + 1),
          updatedAt: Value(_clock()),
        ));
      }
    });
  }

  static String _dayKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
}

class _CachedSnapshot {
  const _CachedSnapshot({required this.weather, required this.fetchedAt});
  final MergedWeather weather;
  final DateTime fetchedAt;
}
