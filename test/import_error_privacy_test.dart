import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/app/providers.dart';
import 'package:student_overview/data/db/app_database.dart';
import 'package:student_overview/features/timetable/timetable_page.dart';

/// R15 W3：文件导入失败时，日志口（debugPrint）与界面提示都不回显用户表格原文。
///
/// 解析器层的文案/日志在 `excel_timetable_parser_test.dart` 里钉；这里走
/// `TimetablePage` 的真实导入链路，验证 `_importFile` 的 catch 日志口不会把
/// FormatException 以外的异常原文（可能带文件路径/内容）或表格原文写进日志。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('cn.pcxx.student_overview/pdf');
  const personName = '张三';
  const studentId = '00000000';
  const title = '2026 秋季课表 张三 00000000';

  late AppDatabase db;
  late Directory tmp;
  late List<String> captured;
  String? pickResult;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    tmp = Directory.systemTemp.createTempSync('r15_import_privacy_');
    captured = <String>[];
    pickResult = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'pickFile') return pickResult;
      if (call.method == 'pickPdf') return null;
      return null;
    });
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    await db.close();
    try {
      tmp.deleteSync(recursive: true);
    } catch (_) {}
  });

  /// 捕获 debugPrint 输出；必须在测试体结束前（finally）还原，否则
  /// flutter_test 的「foundation debug variable 被改动」不变量会判失败。
  Future<void> withCapturedDebugPrint(Future<void> Function() body) async {
    final original = debugPrint;
    debugPrint = (String? message, {int? wrapWidth}) {
      if (message != null) captured.add(message);
    };
    try {
      await body();
    } finally {
      debugPrint = original;
    }
  }

  Future<void> pumpPage(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [dbProvider.overrideWithValue(db)],
        child: const MaterialApp(home: TimetablePage()),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> pumpUntil(WidgetTester tester, Finder finder) async {
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      if (finder.evaluate().isNotEmpty) return;
    }
  }

  Future<void> pickFile(WidgetTester tester, String path) async {
    pickResult = path;
    await tester.tap(find.byKey(const ValueKey('import-file-empty')));
    await tester.pump();
  }

  List<String> importFailureLogs() =>
      captured.where((m) => m.startsWith('文件导入失败：')).toList();

  void expectNoRaw(String text) {
    for (final forbidden in [
      personName,
      studentId,
      title,
      '2026 秋季课表',
      '“',
      '当前表头',
      '工作表「',
    ]) {
      expect(text, isNot(contains(forbidden)), reason: forbidden);
    }
  }

  String visibleText(WidgetTester tester) => tester
      .widgetList<Text>(find.byType(Text))
      .map((t) => t.data ?? '')
      .join('\n');

  testWidgets('CSV 坏行：界面与失败日志都不回显姓名/学号/表头原文', (tester) async {
    final bad = File('${tmp.path}/bad_row.csv')
      ..writeAsStringSync(
        '$title\r\n'
        '课程名称,星期,节次,周次,教室\r\n'
        '高数,$personName,1-2,1-16,$studentId\r\n',
      );
    await withCapturedDebugPrint(() async {
      await pumpPage(tester);
      await pickFile(tester, bad.path);
      await pumpUntil(tester, find.textContaining('第 3 行「星期」看不懂'));

      final failureLogs = importFailureLogs();
      expect(failureLogs, hasLength(1));
      expect(
        failureLogs.single,
        contains('文件导入失败：FormatException：第 3 行「星期」看不懂'),
      );
      expectNoRaw(failureLogs.single);
      expectNoRaw(captured.join('\n'));

      // 界面提示同样是「行号 + 字段名」，整页文字都不带表格原文。
      expect(
        find.text('这份课表没能导入：第 3 行「星期」看不懂，请检查这一列。'),
        findsOneWidget,
      );
      expectNoRaw(visibleText(tester));
    });
  });

  testWidgets('CSV 坏表头：界面与失败日志都不回显当前表头/第一行原文', (tester) async {
    final bad = File('${tmp.path}/bad_header.csv')
      ..writeAsStringSync(
        '$title\r\n'
        '姓名,学号,备注\r\n'
        '$personName,$studentId,说明第 1 行\r\n',
      );
    await withCapturedDebugPrint(() async {
      await pumpPage(tester);
      await pickFile(tester, bad.path);
      await pumpUntil(tester, find.textContaining('没认出 CSV 的表头'));

      final failureLogs = importFailureLogs();
      expect(failureLogs, hasLength(1));
      expect(
        failureLogs.single,
        contains('文件导入失败：FormatException：没认出 CSV 的表头'),
      );
      expectNoRaw(failureLogs.single);
      expectNoRaw(captured.join('\n'));

      expect(find.textContaining('这份课表没能导入：没认出 CSV 的表头'), findsOneWidget);
      expect(find.textContaining('当前表头'), findsNothing);
      expect(find.textContaining('说明第 1 行'), findsNothing);
      expectNoRaw(visibleText(tester));
    });
  });

  testWidgets('非 FormatException：失败日志只记 runtimeType，不带文件路径/表格原文', (tester) async {
    // 不创建文件：readImportBytes 的 lengthSync 抛 PathNotFoundException（非 FormatException）。
    // 旧写法 `$e` 会把 FileSystemException 里的路径与英文原因写进日志。
    final missing = '${tmp.path}/张三_00000000.csv';
    await withCapturedDebugPrint(() async {
      await pumpPage(tester);
      await pickFile(tester, missing);
      await pumpUntil(tester, find.textContaining('这个文件打不开或不是课表文件'));

      final failureLogs = importFailureLogs();
      expect(failureLogs, hasLength(1));
      expect(failureLogs.single, startsWith('文件导入失败：'));
      expect(failureLogs.single, isNot(contains('Cannot open')));
      expect(failureLogs.single, isNot(contains(missing)));
      expectNoRaw(failureLogs.single);
      expectNoRaw(captured.join('\n'));

      expect(find.textContaining('这个文件打不开或不是课表文件'), findsOneWidget);
      expect(find.textContaining('Exception'), findsNothing);
      expectNoRaw(visibleText(tester));
    });
  });
}
