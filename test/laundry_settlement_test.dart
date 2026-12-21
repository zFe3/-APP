import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/app/providers.dart';
import 'package:student_overview/core/constants/enums.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/data/repositories/wardrobe_repository.dart';
import 'package:student_overview/domain/laundry.dart';
import 'package:student_overview/domain/models.dart';
import 'package:student_overview/features/wardrobe/wardrobe_page.dart';

/// R16 W1：启动（首页篮子/Provider 初始化）与打开衣柜时结算到期晾晒。
void main() {
  late AppDatabase db;
  late DateTime now;
  late WardrobeRepository repo;
  late int coatId;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    now = DateTime(2026, 12, 21, 20);
    repo = WardrobeRepository(db, clock: () => now);
    coatId = await repo.addClothing(
      const ClothingItem(
        id: 'x',
        name: '冲锋衣',
        role: LayerRole.shell,
        warmth: 6,
        category: 'coat',
      ),
    );
    await repo.sendToLaundry(
      LaundryRef(kind: LaundryKind.clothing, id: coatId, name: '冲锋衣'),
    );
    await repo.washAll(); // 12-21 20:00 洗完，+2 天 = 12-23 可穿
  });

  tearDown(() => db.close());

  test('启动时脏衣篓 Provider 读取即结算：到期件回可穿、不再计入篮子', () async {
    now = DateTime(2026, 12, 23, 0, 0);
    final container = ProviderContainer(
      overrides: [
        dbProvider.overrideWithValue(db),
        laundryClockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(container.dispose);

    final items = await container.read(laundryProvider.future);
    expect(items, isEmpty);
    final row = await (db.select(
      db.clothings,
    )..where((t) => t.id.equals(coatId))).getSingle();
    expect(row.status, WearStatus.available, reason: '到期自动回可穿');
    expect(row.laundryDoneAt, isNull);
  });

  testWidgets('打开衣柜时结算：到期件重新出现在衣柜列表', (tester) async {
    now = DateTime(2026, 12, 23, 0, 0);
    tester.view.physicalSize = const Size(420, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dbProvider.overrideWithValue(db),
          laundryClockProvider.overrideWithValue(() => now),
          todoClockProvider.overrideWithValue(() => now),
          focusClockProvider.overrideWithValue(() => now),
        ],
        child: const MaterialApp(home: WardrobePage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('冲锋衣'), findsOneWidget);
    expect(find.byKey(Key('wardrobe-menu-clothing-$coatId')), findsOneWidget);
    final row = await (db.select(
      db.clothings,
    )..where((t) => t.id.equals(coatId))).getSingle();
    expect(row.status, WearStatus.available);
  });
}
