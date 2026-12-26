import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/enums.dart';
import '../data/datasources/weather/weather_clients.dart';
import '../data/db/app_database.dart';
import '../data/pdf_import_service.dart';
import '../data/reminders/daily_reminder_service.dart';
import '../data/reminders/reminder_platform.dart';
import '../data/repositories/focus_repository.dart';
import '../data/repositories/outfit_repository.dart';
import '../data/repositories/schedule_repository.dart';
import '../data/repositories/todo_repository.dart';
import '../data/repositories/wardrobe_repository.dart';
import '../data/repositories/weather_repository.dart';
import '../data/secure_key_store.dart';
import '../data/weather_service.dart';
import '../domain/day_agenda.dart';
import '../domain/focus_summary.dart';
import '../domain/laundry.dart';
import '../domain/outfit_service.dart';
import '../domain/outfit_view.dart';
import '../domain/todo.dart';
import '../domain/timetable/period_times.dart';
import '../domain/timetable/week_mask.dart';
import '../domain/weather_condition.dart';
import '../domain/weather_digest.dart';

final dbProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

/// 待办用的「现在」。单测/Widget 测试可覆盖成固定时间，避免跨天抖动。
final todoClockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// 洗衣/晾晒按天结算用的「现在」。单测/Widget 测试可覆盖成固定时间。
final laundryClockProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);

/// 今日穿搭（锁定/手动方案/落库）用的「现在」。默认跟洗衣时钟一致，
/// 测试覆盖 `laundryClockProvider` 即可同时固定两者。
final outfitClockProvider = Provider<DateTime Function()>(
  (ref) => ref.watch(laundryClockProvider),
);

/// 用接口类型暴露，测试里可替换成内存实现（secure storage 在单测里没有平台通道）
final credentialStoreProvider = Provider<CredentialStore>(
  (ref) => SecureKeyStore(),
);

final weatherRepositoryProvider = Provider<WeatherRepository>(
  (ref) => WeatherRepository(
    db: ref.watch(dbProvider),
    service: WeatherService(reference: OpenMeteoClient()),
  ),
);

/// 通知/预取平台能力。单测/Widget 测试可替换成内存假实现。
final reminderPlatformProvider = Provider<ReminderPlatform>(
  (ref) => PluginReminderPlatform(),
);

/// 每日提醒业务层：排程、预取、启动兜底与设置读写。
final dailyReminderServiceProvider = Provider<DailyReminderService>(
  (ref) => DailyReminderService(
    db: ref.watch(dbProvider),
    weatherRepository: ref.watch(weatherRepositoryProvider),
    platform: ref.watch(reminderPlatformProvider),
    credentialStore: ref.watch(credentialStoreProvider),
  ),
);

final wardrobeRepositoryProvider = Provider<WardrobeRepository>(
  (ref) => WardrobeRepository(
    ref.watch(dbProvider),
    clock: ref.watch(laundryClockProvider),
  ),
);

final todoRepositoryProvider = Provider<TodoRepository>(
  (ref) => TodoRepository(
    ref.watch(dbProvider),
    clock: ref.watch(todoClockProvider),
  ),
);

/// 待办列表状态：所有写操作成功后刷新同一份列表，首页卡与待办页同步更新。
class TodosController extends AsyncNotifier<List<Todo>> {
  @override
  Future<List<Todo>> build() => ref.watch(todoRepositoryProvider).all();

  TodoRepository get _repo => ref.read(todoRepositoryProvider);

  Future<void> _reload() async {
    state = AsyncData(await _repo.all());
  }

  Future<void> add({
    required String title,
    String? note,
    int? startAt,
    int? dueAt,
    String? dueLabel,
    int priority = 1,
  }) async {
    await _repo.add(
      title: title,
      note: note,
      startAt: startAt,
      dueAt: dueAt,
      dueLabel: dueLabel,
      priority: priority,
    );
    await _reload();
  }

  Future<void> updateTodo(
    int id, {
    required String title,
    String? note,
    int? startAt,
    int? dueAt,
    String? dueLabel,
    required int priority,
  }) async {
    await _repo.update(
      id,
      title: title,
      note: note,
      startAt: startAt,
      dueAt: dueAt,
      dueLabel: dueLabel,
      priority: priority,
    );
    await _reload();
  }

  Future<void> setDone(int id, bool done) async {
    await _repo.setDone(id, done);
    await _reload();
  }

  Future<void> delete(int id) async {
    await _repo.delete(id);
    await _reload();
  }

  Future<void> reload() => _reload();
}

final todosProvider = AsyncNotifierProvider<TodosController, List<Todo>>(
  TodosController.new,
);

/// 待办分组（逾期/今天/明天/以后/无日期/已完成）；随列表与固定时钟刷新。
final todoBoardProvider = Provider<AsyncValue<TodoBoard>>((ref) {
  final now = ref.watch(todoClockProvider)();
  return ref.watch(todosProvider).whenData((todos) => groupTodos(todos, now));
});

/// 专注钟用的「现在」。单测/Widget 测试可覆盖成固定时间，避免跨秒/跨天抖动。
final focusClockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

final focusRepositoryProvider = Provider<FocusRepository>(
  (ref) => FocusRepository(
    ref.watch(dbProvider),
    clock: ref.watch(focusClockProvider),
  ),
);

/// 今日专注统计（来自 DB）。完成一次专注后由 FocusController invalidate；
/// 首页卡返回时也会再 invalidate 一次，保证跨页一致。
final focusTodaySummaryProvider = FutureProvider<FocusTodaySummary>((
  ref,
) async {
  final now = ref.watch(focusClockProvider)();
  return ref.watch(focusRepositoryProvider).todaySummary(now);
});

final outfitRepositoryProvider = Provider<OutfitRepository>(
  (ref) => OutfitRepository(ref.watch(dbProvider)),
);

/// UI 用（需要行 id 做删除）
final wardrobeRowsProvider = FutureProvider<List<Clothing>>(
  (ref) => ref.watch(wardrobeRepositoryProvider).rows(),
);

final shoeRowsProvider = FutureProvider<List<Shoe>>(
  (ref) => ref.watch(wardrobeRepositoryProvider).shoeRows(),
);

/// 脏衣篓：清洗中 + 晾晒中。构造/刷新时先结算到期项；所有写操作完成后
/// 刷新这里并让衣柜、推荐、反馈一起重算。
class LaundryController extends AsyncNotifier<List<LaundryItem>> {
  @override
  Future<List<LaundryItem>> build() =>
      ref.watch(wardrobeRepositoryProvider).laundryItems();

  WardrobeRepository get _repo => ref.read(wardrobeRepositoryProvider);

  Future<int> sendToLaundry(LaundryRef item) async {
    final changed = await _repo.sendToLaundry(item);
    await _refresh();
    return changed;
  }

  Future<int> washAll() async {
    final changed = await _repo.washAll();
    await _refresh();
    return changed;
  }

  Future<void> setDryDays(LaundryRef item, int days) async {
    await _repo.setDryDays(item, days);
    await _refresh();
  }

  Future<void> markDrying(LaundryRef item) async {
    await _repo.markDrying(item);
    await _refresh();
  }

  Future<void> markWashing(LaundryRef item) async {
    await _repo.markWashing(item);
    await _refresh();
  }

  Future<void> markAvailable(LaundryRef item) async {
    await _repo.markAvailable(item);
    await _refresh();
  }

  /// 页面打开/回到前台时调用：先结算到期项，再刷新所有依赖视图。
  Future<void> reload() async {
    await _refresh();
  }

  Future<void> _refresh() async {
    state = AsyncData(await _repo.laundryItems());
    ref.invalidate(wardrobeRowsProvider);
    ref.invalidate(shoeRowsProvider);
    // 不在这里直接 invalidate outfitDeck / outfitLock / manual / today：
    // 它们（直接或经 outfitLockProvider）依赖 laundryProvider / rows；洗衣状态
    // 与 rows 一更新就会沿依赖图重建。若再从洗衣控制器反向 invalidate，Riverpod
    // 会判定为「依赖自己的下游」而抛 CircularDependencyError。
  }
}

final laundryProvider =
    AsyncNotifierProvider<LaundryController, List<LaundryItem>>(
      LaundryController.new,
    );

/// 今天有没有体育课、在哪上。null = 没有体育课，或者还没判断出来。
///
/// 两层：课表里查得到就用课表的（auto），查不到或查错了就用用户手点的
/// （overridden）。手点优先，因为用户就在现场；但一旦改过课表，可以用
/// 「按课表」这个选项把手动状态清掉。
class PeSelection {
  const PeSelection({this.overridden = false, this.venue});

  final bool overridden;
  final PeVenue? venue;
}

class PeToday extends Notifier<PeSelection> {
  @override
  PeSelection build() => const PeSelection();

  void choose(PeVenue? venue) =>
      state = PeSelection(overridden: true, venue: venue);

  void useAuto() => state = const PeSelection();
}

final peTodayProvider = NotifierProvider<PeToday, PeSelection>(PeToday.new);

final scheduleRepositoryProvider = Provider<ScheduleRepository>(
  (ref) => ScheduleRepository(ref.watch(dbProvider)),
);

final scheduleSlotsProvider = FutureProvider<List<ScheduleSlot>>(
  (ref) => ref.watch(scheduleRepositoryProvider).all(),
);

/// 学期开学日与最大周数（截图导入时可为空；PDF 导入后供周次切换用）。
final scheduleSemesterProvider =
    FutureProvider<({String? start, int? maxWeek})>(
      (ref) => ref.watch(scheduleRepositoryProvider).semesterInfo(),
    );

/// 没有排课时间的课程（PDF 的「未排课」页）。
final unscheduledCoursesProvider = FutureProvider<List<UnscheduledCourse>>(
  (ref) => ref.watch(scheduleRepositoryProvider).unscheduledCourses(),
);

final pdfImportServiceProvider = Provider<PdfImportService>(
  (ref) => const PdfImportService(),
);

/// 课表作息：导入截图时记下来的那份；没有就用本机默认作息。
final schedulePeriodsProvider = FutureProvider<List<PeriodTime>>((ref) async {
  final stored = await ref.watch(scheduleRepositoryProvider).periodTimes();
  return stored.isEmpty ? kDefaultPeriodTimes : stored;
});

/// 今天到底算不算有体育课：手点优先，否则看课表。
///
/// 课表判断要带上「今天是第几周」：体育课可能只在 4–15 周上，不能因为
/// 课表里有这门课就说今天有。没有开学日（截图导入）时周次为 null，
/// 由 [peVenueFor] 只认不设周次限制的课。
final todayPeProvider = Provider<PeVenue?>((ref) {
  final selection = ref.watch(peTodayProvider);
  if (selection.overridden) return selection.venue;
  final slots = ref.watch(scheduleSlotsProvider).value;
  if (slots == null || slots.isEmpty) return null;
  final semester = ref.watch(scheduleSemesterProvider).value;
  final start = parseDateOnly(semester?.start);
  final now = DateTime.now();
  final week = start == null ? null : weekNumberFor(now, start);
  return peVenueFor(slots, now, week: week);
});

/// 首页聚合卡一次算好的今天 / 明天两份数据。
class DayAgendaPair {
  const DayAgendaPair({required this.today, required this.tomorrow});

  final DayAgenda today;
  final DayAgenda tomorrow;
}

/// 首页「今天 / 明天」聚合卡数据：该日课程 + 待办按分钟混排、两类各自截断。
///
/// 「现在」复用 [todoClockProvider]（与待办分组同一时刻，测试可覆盖）；
/// 明天先 `today + 1 天` 再算周次（周日 → 周一自然进下一周）。
/// 课程/待办/混排/截断全走 [buildDayAgenda]。
final dayAgendaProvider = FutureProvider<DayAgendaPair>((ref) async {
  final now = ref.watch(todoClockProvider)();
  final today = todoDateOnly(now);
  final tomorrow = DateTime(today.year, today.month, today.day + 1);

  var slots = const <ScheduleSlot>[];
  try {
    slots = await ref.watch(scheduleSlotsProvider.future);
  } catch (_) {
    slots = const <ScheduleSlot>[];
  }
  ({String? start, int? maxWeek})? semester;
  try {
    semester = await ref.watch(scheduleSemesterProvider.future);
  } catch (_) {
    semester = null;
  }
  var periods = kDefaultPeriodTimes;
  try {
    periods = await ref.watch(schedulePeriodsProvider.future);
  } catch (_) {
    periods = kDefaultPeriodTimes;
  }
  if (periods.isEmpty) periods = kDefaultPeriodTimes;

  // 等待办列表就绪后再读 todoBoardProvider：保证与分组同一时刻、同一份数据。
  await ref.watch(todosProvider.future);
  final board = ref.watch(todoBoardProvider).value ?? TodoBoard.empty;
  final semesterStart = parseDateOnly(semester?.start);

  return DayAgendaPair(
    today: buildDayAgenda(
      day: today,
      slots: slots,
      board: board,
      semesterStart: semesterStart,
      isToday: true,
      periods: periods,
    ),
    tomorrow: buildDayAgenda(
      day: tomorrow,
      slots: slots,
      board: board,
      semesterStart: semesterStart,
      isToday: false,
      periods: periods,
    ),
  );
});

/// 今日穿搭的候选队列（第一项就是推荐的那套，后面的供「换一套」）。
///
/// 只保留**换了衣服**的候选：配件和鞋不算换了一套，否则按一下按钮看起来
/// 什么都没变。
final outfitDeckProvider = FutureProvider<List<OutfitRecommendation>>((
  ref,
) async {
  // 锁定时不重算、不落库：直接返回空队列，首页改读锁定快照。
  final lock = await ref.watch(outfitLockProvider.future);
  if (lock != null) return const [];

  final result = await ref.watch(weatherProvider.future);
  if (result == null || !result.hasData) return const [];

  final rows = await ref.watch(wardrobeRowsProvider.future);
  if (rows.isEmpty) return const [];
  final shoes = await ref.watch(shoeRowsProvider.future);
  final peVenue = ref.watch(todayPeProvider);

  final digest = WeatherDigest.from(result.weather!);
  final repo = ref.watch(outfitRepositoryProvider);
  final now = ref.watch(outfitClockProvider)();
  // R18：当前整点天气现象/气温/体感随推荐一起带出，穿搭卡与天气卡共用同源。
  final weatherNow = weatherNowOf(result.weather!.hours, now);
  // 个体偏置：老说冷就把需求整体抬一点。读不到就当 0，不影响出方案。
  var bias = 0.0;
  try {
    bias = await repo.biasFor(digest.commuteFeels);
  } catch (_) {
    bias = 0;
  }

  final deck = const OutfitService().recommendAll(
    digest: digest,
    wardrobe: rows.map(clothingToDomain).toList(),
    shoes: shoes.map(shoeToDomain).toList(),
    activity: peVenue == null ? Activity.lesson : Activity.pe,
    peVenue: peVenue,
    rBias: bias,
    weatherNow: weatherNow,
  );

  // 落库：不是为了历史，是为了让「今天这身怎么样」这条反馈有个落点。
  // 存不进去也不该让首页没穿搭，所以整段吞掉异常。
  if (deck.isNotEmpty) {
    try {
      // 已有可穿的手动方案时不要用推荐覆盖它；重启后仍展示用户手动那套。
      final hasManual = await repo.hasWearableManual(now);
      if (!hasManual) {
        final city = await ref.watch(defaultCityProvider.future);
        await repo.saveToday(
          rec: deck.first,
          day: now,
          cityName: city?.name ?? '',
          cityId: city?.id,
        );
      }
    } catch (_) {
      // 忽略：只影响反馈，不影响推荐
    }
  }
  return deck;
});

/// 今天的推荐落库记录（含已提交的反馈），给反馈条用。
final todayOutfitProvider = FutureProvider<OutfitLog?>((ref) async {
  await ref.watch(outfitDeckProvider.future);
  final now = ref.watch(outfitClockProvider)();
  return ref.watch(outfitRepositoryProvider).today(outfitDateKey(now));
});

/// 今日锁定快照；null = 未锁定。锁定期间所有重算入口都改读它。
///
/// 依赖 `laundryProvider`：启动/回前台结算洗衣时顺带按「今天」重新判断一次，
/// 跨天后旧快照自然失效（只认当天日期键）。
final outfitLockProvider = FutureProvider<OutfitView?>((ref) async {
  await ref.watch(laundryProvider.future);
  final now = ref.watch(outfitClockProvider)();
  return ref.watch(outfitRepositoryProvider).activeLock(now);
});

/// 今天已保存的手动方案（`is_manual=1` 且引用的衣/鞋仍可穿）；锁定时不读。
final manualOutfitProvider = FutureProvider<OutfitView?>((ref) async {
  final lock = await ref.watch(outfitLockProvider.future);
  if (lock != null) return null;
  // 衣柜/鞋柜一变（洗衣、编辑、归档）就重读手动方案：不可穿的件会让它失效，
  // 未锁定时回到推荐入口重算补位。
  await ref.watch(wardrobeRowsProvider.future);
  await ref.watch(shoeRowsProvider.future);
  final now = ref.watch(outfitClockProvider)();
  final peVenue = ref.watch(todayPeProvider);
  final repo = ref.watch(outfitRepositoryProvider);
  WeatherDigest? digest;
  WeatherNow? weatherNow;
  var bias = 0.0;
  try {
    final result = await ref.watch(weatherProvider.future);
    if (result != null && result.hasData) {
      digest = WeatherDigest.from(result.weather!);
      weatherNow = weatherNowOf(result.weather!.hours, now);
      // R22：手动方案卡片要显示冷热结论，评估口径与推荐一致（含个人偏置）。
      try {
        bias = await repo.biasFor(digest.commuteFeels);
      } catch (_) {
        bias = 0;
      }
    }
  } catch (_) {
    // 没天气也能显示手动那套；只隐藏天气行。
  }
  return repo.manualView(
    now,
    digest: digest,
    weatherNow: weatherNow,
    activity: peVenue == null ? Activity.lesson : Activity.pe,
    peVenue: peVenue,
    rBias: bias,
  );
});

/// 「今天这身穿着怎么样」——一次点击写进 `calibration_bins`，并**立刻**重算。
///
/// 立刻重算是有意的：用户说「有点冷」就该当场看到厚一点的那套，否则他只能
/// 手动加衣服，而这正是这个功能想免掉的事。重算后偏置还在（最多 0.45 clo），
/// 觉得还冷可以接着点，一次一点地逼近。
///
/// R26 批复补充 4：「正好」是**零写入**——`submit` / `submitManual` 锁检查后
/// 直接 `state = null; return;`，不读/写 DB、不调 `recordFeedback`、不挪偏置、
/// 不重算/不换套，只清掉旧提示。冷/热反馈照旧写校准并重算；手动方案上的
/// 反馈只写校准、不重算/覆盖手动，下一轮推荐才用得上。
///
/// R26 批复补充 2：提示条只显示**同日同城**的反馈——`FeedbackVote` 记下
/// `dayKey`（`outfitDateKey(now)`）与 `cityId`（`defaultCityProvider` 的 id，
/// 可 null），跨天/换城后旧提示不显示。
class FeedbackVote {
  const FeedbackVote({
    required this.key,
    required this.feedback,
    required this.dayKey,
    required this.cityId,
    this.calibration,
    this.manual = false,
  });

  /// 评价的是哪一套（衣物签名 + 体感），换一套或换到温度不同的城市都会变
  final String key;
  final Feedback feedback;

  /// 这次评价所属的日期键（`outfitDateKey(now)`）：跨天后旧提示不再显示。
  final String dayKey;

  /// 这次评价时默认城市的 id（可 null=还没有城市）：换城后旧提示不再显示。
  final int? cityId;

  /// 这次反馈对当前温度段偏置的实际影响；「正好」零写入、不动偏置，
  /// 不产生提示（state = null）；手动/自动都只显示同日同城的 `calibration`。
  final FeedbackCalibration? calibration;

  /// 是否手动方案上的反馈：决定提示文案（手动只用于之后推荐校准，不重算）；
  /// 手动/自动的提示互不串（显示条件要求 `vote.manual == 当前模式`）。
  final bool manual;
}

/// 一套穿搭 + 它对应的天气 = 一次「评价对象」。
///
/// 只用品物签名不够：换到另一座城市但恰好穿同一套衣服时，用户会看到上一条
/// 评价还挂在那儿。体感温度进 key 之后就不会了。
String outfitVoteKey(OutfitRecommendation rec) {
  final half = (rec.digest.feels * 2).round();
  return '${rec.solution.garmentSignature}@$half';
}

class OutfitFeedback extends Notifier<FeedbackVote?> {
  @override
  FeedbackVote? build() => null;

  Future<void> submit({
    required OutfitRecommendation rec,
    required Feedback feedback,
  }) async {
    final repo = ref.read(outfitRepositoryProvider);
    final now = ref.read(outfitClockProvider)();
    if (await repo.activeLock(now) != null) return;

    // R26 批复补充 4：「正好」零写入——不读/写 DB、不调 recordFeedback、不挪偏置、
    // 不重算/不换套；只清掉旧提示（state = null）。
    if (feedback == Feedback.justRight) {
      state = null;
      return;
    }
    final key = outfitVoteKey(rec);

    final result = await ref.read(weatherProvider.future);
    final feels = result != null && result.hasData
        ? WeatherDigest.from(result.weather!).commuteFeels
        : 0.0;

    // 先把"正在评价的这套"落库：用户可能点是第二、第三套，落库里得是那一套，
    // 不是默认的第一套，否则反馈记录和实际穿的东西对不上。
    final city = await ref.read(defaultCityProvider.future);
    try {
      await repo.saveToday(
        rec: rec,
        day: now,
        cityName: city?.name ?? '',
        cityId: city?.id,
      );
    } catch (_) {
      // 落库失败也别拦着校准
    }

    // 按注入时钟取当天行（与 saveToday 的 day: now 对齐；不传会退化成真实
    // DateTime.now()，跨天/测试固定时钟时查不到刚写入的行，反馈与校准丢失）。
    final log = await repo.today(outfitDateKey(now));
    if (log == null) return;
    final calibration = await repo.recordFeedback(
      outfitId: log.id,
      feedback: feedback,
      feelsC: feels,
    );

    state = FeedbackVote(
      key: key,
      feedback: feedback,
      dayKey: outfitDateKey(now),
      cityId: city?.id,
      calibration: calibration,
    );
    // 偏置刚被挪过，立刻按新偏置重算这一天的方案
    ref.invalidate(outfitDeckProvider);
    ref.invalidate(todayOutfitProvider);
  }

  /// 手动方案的反馈：记到当前手动那行并写校准，但**不重算/覆盖手动方案**。
  ///
  /// 「正好」与自动套一致走零写入：锁检查后直接清提示返回，不读/写 DB。
  Future<void> submitManual({
    required OutfitView view,
    required Feedback feedback,
  }) async {
    final repo = ref.read(outfitRepositoryProvider);
    final now = ref.read(outfitClockProvider)();
    if (await repo.activeLock(now) != null) return;

    // R26 批复补充 4：「正好」零写入——放在 manualView/today 读取之前返回，
    // 不读/写 DB、不调 recordFeedback、不 invalidate manualOutfitProvider；
    // 只清掉旧提示（state = null）。
    if (feedback == Feedback.justRight) {
      state = null;
      return;
    }

    final current = await repo.manualView(now);
    if (current == null) return;
    final log = await repo.today(outfitDateKey(now));
    if (log == null || !log.isManual) return;
    final city = await ref.read(defaultCityProvider.future);
    final calibration = await repo.recordFeedback(
      outfitId: log.id,
      feedback: feedback,
      feelsC: view.feels,
    );

    state = FeedbackVote(
      key: outfitViewVoteKey(view),
      feedback: feedback,
      dayKey: outfitDateKey(now),
      cityId: city?.id,
      calibration: calibration,
      manual: true,
    );
    ref.invalidate(manualOutfitProvider);
  }

  /// 重置全部温度段的体感校准：清库、清提示，并让推荐/手动方案按默认算法重算。
  ///
  /// 锁定时也允许（只清校准，不动锁定快照）；锁定视图的推荐队列仍走短路。
  Future<void> resetCalibration() async {
    final repo = ref.read(outfitRepositoryProvider);
    await repo.resetCalibration();
    state = null;
    ref.invalidate(outfitDeckProvider);
    ref.invalidate(todayOutfitProvider);
    ref.invalidate(manualOutfitProvider);
  }
}

final outfitFeedbackProvider = NotifierProvider<OutfitFeedback, FeedbackVote?>(
  OutfitFeedback.new,
);

/// 今日穿搭；null 表示"还算不出来"（没天气或衣柜为空）
final outfitProvider = FutureProvider<OutfitRecommendation?>((ref) async {
  final deck = await ref.watch(outfitDeckProvider.future);
  return deck.isEmpty ? null : deck.first;
});

/// 单行用户档案；null 表示还没走完引导
final profileProvider = FutureProvider<UserProfile?>((ref) async {
  final db = ref.watch(dbProvider);
  final rows = await db.select(db.userProfiles).get();
  return rows.isEmpty ? null : rows.first;
});

final defaultCityProvider = FutureProvider<City?>((ref) async {
  final profile = await ref.watch(profileProvider.future);
  final cityId = profile?.defaultCityId;
  if (cityId == null) return null;
  final db = ref.watch(dbProvider);
  return (db.select(
    db.cities,
  )..where((t) => t.id.equals(cityId))).getSingleOrNull();
});

final credentialsProvider = FutureProvider<WeatherCredentials?>(
  (ref) => ref.watch(credentialStoreProvider).read(),
);

/// 首页的天气：null 表示还没选城市
final weatherProvider = FutureProvider<WeatherLoadResult?>((ref) async {
  final city = await ref.watch(defaultCityProvider.future);
  if (city == null) return null;
  final creds = await ref.watch(credentialsProvider.future);
  final repo = ref.watch(weatherRepositoryProvider);
  final reminderService = ref.read(dailyReminderServiceProvider);
  final result = await repo.load(
    city: city,
    qweather: creds == null ? null : QWeatherClient(credentials: creds),
  );
  // 每次天气加载完（含缓存命中与失败降级）都把「下一次通知」按最新结果重排：
  // 这就是「打开 App 发现缓存旧了 → 重拉 → 重排」的落点。
  // onWeatherLoaded 自己吞掉异常，不阻塞首页，也不影响天气结果。
  unawaited(reminderService.onWeatherLoaded(result));
  return result;
});
