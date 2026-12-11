import 'package:drift/drift.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_overview/core/constants/enums.dart';
import 'package:student_overview/data/db/app_database.dart';

import 'generated/schema.dart';

/// 迁移验证：用真实的 v1 库跑一遍升级，而不是"我觉得 onUpgrade 写对了"。
///
/// 这是纯本地应用最重要的一道保险——用户手机上的库只升不降，
/// 迁移写错就是数据全丢。
void main() {
  late SchemaVerifier verifier;

  setUpAll(() {
    verifier = SchemaVerifier(GeneratedHelper());
  });

  test('v1 → v2：只剩新增表，旧数据不丢', () async {
    // 1. 从 v1 结构建库（等价于老版本用户升级前的状态）
    final connection = await verifier.startAt(1);
    final db = AppDatabase.forTesting(connection);

    // 2. 写入一条"老数据"（v1 就有 weather_snapshots）
    final cityId = await db.into(db.cities).insert(CitiesCompanion.insert(
          name: '大连',
          latitude: 38.95,
          longitude: 121.58,
          createdAt: DateTime(2026, 12, 7),
        ));
    await db.into(db.weatherSnapshots).insert(
          WeatherSnapshotsCompanion.insert(
            cityId: cityId,
            observedFor: DateTime(2026, 12, 7),
            fetchedAt: DateTime(2026, 12, 7, 7),
            source: WeatherSource.merged,
            feelsUsed: const Value(-12.0),
            hourlyJson: const Value('[]'),
          ),
        );

    // 3. 升级到 v2 并校验结构
    await verifier.migrateAndValidate(db, 2);

    // 4. 老数据还在，新表可用
    final snapshots = await db.select(db.weatherSnapshots).get();
    expect(snapshots, hasLength(1));
    expect(snapshots.single.feelsUsed, -12.0);

    await db.into(db.apiUsages).insert(ApiUsagesCompanion.insert(
          day: '2026-12-07',
          source: 'qweather',
          calls: const Value(3),
          updatedAt: DateTime(2026, 12, 7, 8),
        ));
    expect(await db.select(db.apiUsages).get(), hasLength(1));

    await db.close();
  });

  test('v2 全新建库结构正确', () async {
    final connection = await verifier.startAt(2);
    final db = AppDatabase.forTesting(connection);
    await verifier.migrateAndValidate(db, 2);
    await db.close();
  });
}
