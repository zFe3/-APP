import 'package:drift/drift.dart';

import '../../domain/reminder_settings.dart';
import '../db/app_database.dart';

/// 每日提醒设置的读写。字段早就存在于 `user_profiles`（notify_*），
/// 本仓库只是把它们包成领域对象，**不新增表、不改 schema**。
class ReminderSettingsRepository {
  ReminderSettingsRepository(this._db);

  final AppDatabase _db;

  Future<ReminderSettings> read() async {
    final row = await (_db.select(_db.userProfiles)
          ..where((t) => t.id.equals(1)))
        .getSingleOrNull();
    if (row == null) return const ReminderSettings();
    return ReminderSettings(
      enabled: row.notifyEnabled,
      hour: row.notifyHour.clamp(0, 23),
      minute: row.notifyMinute.clamp(0, 59),
    );
  }

  /// 更新既有档案。设置页只有走完引导后才会出现，档案应已存在；
  /// 若没有档案，明确报错而不是偷偷插入一行把引导页跳过。
  Future<void> write(ReminderSettings settings) async {
    final changed = await (_db.update(_db.userProfiles)
          ..where((t) => t.id.equals(1)))
        .write(
      UserProfilesCompanion(
        notifyEnabled: Value(settings.enabled),
        notifyHour: Value(settings.hour.clamp(0, 23)),
        notifyMinute: Value(settings.minute.clamp(0, 59)),
        updatedAt: Value(DateTime.now()),
      ),
    );
    if (changed == 0) {
      throw StateError('用户档案尚未创建，无法保存每日提醒设置');
    }
  }
}
