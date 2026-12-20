import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/app/providers.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/data/repositories/todo_repository.dart';
import 'package:student_overview/domain/todo.dart';
import 'package:student_overview/features/home/widgets/todo_card.dart';

/// R15 W2：首页「今天」卡也按新口径——已开始（含截止在未来/无截止）的都在今天，
/// 明天才开始的和旧「无日期」不占今天。
void main() {
  late AppDatabase db;
  late DateTime clock;
  late TodoRepository repo;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    clock = DateTime(2026, 12, 21, 10); // 周一
    repo = TodoRepository(db, clock: () => clock);
  });

  tearDown(() => db.close());

  testWidgets('首页卡：昨天/今天开始的未来截止与无截止都显示；明天才开始和旧无日期不显示', (tester) async {
    await repo.add(
      title: '昨天开始',
      startAt: todoMs(DateTime(2026, 12, 20)),
      dueAt: todoMs(DateTime(2026, 12, 25)),
    );
    await repo.add(
      title: '今天开始无截止',
      startAt: todoMs(DateTime(2026, 12, 21)),
    );
    await repo.add(
      title: '今天开始后天截止',
      startAt: todoMs(DateTime(2026, 12, 21)),
      dueAt: todoMs(DateTime(2026, 12, 23)),
    );
    await repo.add(
      title: '明天才开始',
      startAt: todoMs(DateTime(2026, 12, 22)),
      dueAt: todoMs(DateTime(2026, 12, 22)),
    );
    await repo.add(title: '旧无日期');
    final doneId = await repo.add(
      title: '已完成',
      startAt: todoMs(DateTime(2026, 12, 20)),
      dueAt: todoMs(DateTime(2026, 12, 20)),
    );
    await repo.setDone(doneId, true);

    tester.view.physicalSize = const Size(420, 950);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dbProvider.overrideWithValue(db),
          todoClockProvider.overrideWithValue(() => clock),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              padding: EdgeInsets.all(16),
              child: HomeTodoCard(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('昨天开始'), findsOneWidget);
    expect(find.text('今天开始无截止'), findsOneWidget);
    expect(find.text('今天开始后天截止'), findsOneWidget);
    expect(find.text('明天才开始'), findsNothing);
    expect(find.text('旧无日期'), findsNothing);
    expect(find.text('已完成'), findsNothing);
    expect(find.byKey(const Key('home-todo-more')), findsNothing);
  });
}
