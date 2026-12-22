import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:student_overview/data/db/app_database.dart';

/// 迁移前备份：按 SQLite 文件头的 user_version 生成 `app.db.v{N}.bak`。
void main() {
  late Directory dir;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('student_overview_backup_');
  });

  tearDown(() async {
    if (await dir.exists()) await dir.delete(recursive: true);
  });

  Future<File> makeDb(int userVersion) async {
    final file = File('${dir.path}/student_overview.sqlite');
    final raw = sqlite3.open(file.path);
    raw.execute('CREATE TABLE IF NOT EXISTS marker (id INTEGER NOT NULL)');
    raw.execute('INSERT INTO marker VALUES (1)');
    raw.execute('PRAGMA user_version = $userVersion');
    raw.close();
    return file;
  }

  test('v4 库打开前复制为 app.db.v4.bak，内容一致', () async {
    final file = await makeDb(4);
    await backupDatabaseBeforeMigration(file, dir.path);

    final bak = File('${dir.path}/app.db.v4.bak');
    expect(await bak.exists(), isTrue);
    expect(await bak.readAsBytes(), await file.readAsBytes());
    expect(await File('${dir.path}/app.db.v3.bak').exists(), isFalse);
  });

  test('v5 库打开前复制为 app.db.v5.bak，内容一致（R14 v6 迁移用）', () async {
    final file = await makeDb(5);
    await backupDatabaseBeforeMigration(file, dir.path);

    final bak = File('${dir.path}/app.db.v5.bak');
    expect(await bak.exists(), isTrue);
    expect(await bak.readAsBytes(), await file.readAsBytes());
    expect(await File('${dir.path}/app.db.v4.bak').exists(), isFalse);
  });

  test('v6 库打开前复制为 app.db.v6.bak，内容一致（R15 v7 迁移用）', () async {
    final file = await makeDb(6);
    await backupDatabaseBeforeMigration(file, dir.path);

    final bak = File('${dir.path}/app.db.v6.bak');
    expect(await bak.exists(), isTrue);
    expect(await bak.readAsBytes(), await file.readAsBytes());
    expect(await File('${dir.path}/app.db.v5.bak').exists(), isFalse);
  });

  test('v7 库打开前复制为 app.db.v7.bak，内容一致（R16 v8 迁移用）', () async {
    final file = await makeDb(7);
    await backupDatabaseBeforeMigration(file, dir.path);

    final bak = File('${dir.path}/app.db.v7.bak');
    expect(await bak.exists(), isTrue);
    expect(await bak.readAsBytes(), await file.readAsBytes());
    expect(await File('${dir.path}/app.db.v6.bak').exists(), isFalse);
  });

  test('v8 库打开前复制为 app.db.v8.bak，内容一致（R17 v9 迁移用）', () async {
    final file = await makeDb(8);
    await backupDatabaseBeforeMigration(file, dir.path);

    final bak = File('${dir.path}/app.db.v8.bak');
    expect(await bak.exists(), isTrue);
    expect(await bak.readAsBytes(), await file.readAsBytes());
    expect(await File('${dir.path}/app.db.v7.bak').exists(), isFalse);
  });

  test('v9 库打开前复制为 app.db.v9.bak，内容一致（R21 v10 迁移用）', () async {
    final file = await makeDb(9);
    await backupDatabaseBeforeMigration(file, dir.path);

    final bak = File('${dir.path}/app.db.v9.bak');
    expect(await bak.exists(), isTrue);
    expect(await bak.readAsBytes(), await file.readAsBytes());
    expect(await File('${dir.path}/app.db.v8.bak').exists(), isFalse);
  });

  test('已是 v10 不备份；备份已存在时不覆盖', () async {
    final v10 = await makeDb(10);
    await backupDatabaseBeforeMigration(v10, dir.path);
    expect(await File('${dir.path}/app.db.v10.bak').exists(), isFalse);

    final sentinel = File('${dir.path}/app.db.v4.bak');
    await sentinel.writeAsString('old-backup');
    await backupDatabaseBeforeMigration(await makeDb(4), dir.path);
    expect(await sentinel.readAsString(), 'old-backup', reason: '每个版本只备份一次');
  });

  test('库文件不存在/太短时静默跳过，不拦启动', () async {
    await backupDatabaseBeforeMigration(
      File('${dir.path}/missing.sqlite'),
      dir.path,
    );
    final short = File('${dir.path}/short.sqlite');
    await short.writeAsBytes(List.filled(10, 0));
    await backupDatabaseBeforeMigration(short, dir.path);
    expect((await dir.list().toList()).whereType<File>(), hasLength(1));
  });
}
