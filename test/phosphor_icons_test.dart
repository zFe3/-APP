import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:student_overview/app/icons/phosphor_icons.dart';

/// R23 W3（P1）：自嵌 Phosphor Regular/Fill + const IconData 表。
///
/// 验收点：
/// - 表内码点/字体家族正确（包内 2.1.0 码点，非 skill 的 9 个旧码点）；
/// - Regular 默认 / Fill 仅用于选中·锁定·强调；同名同码点、字体家族不同；
/// - 全 App 不再引用 Material `Icons.*`，也不引 phosphor_flutter / phosphor_icons
///   等三方图标包（P1 自嵌，只有字体资产 + const 表）；
/// - 字体资产与 MIT 许可随包在仓库内。
void main() {
  group('R23 W3 Phosphor（P1 自嵌）', () {
    test('代表性码点与字体家族与包内 2.1.0 一致', () {
      expect(PhosphorRegular.sun.codePoint, 0xE472);
      expect(PhosphorRegular.sun.fontFamily, 'PhosphorRegular');
      expect(PhosphorRegular.coatHanger.codePoint, 0xE7FE);
      expect(PhosphorRegular.tShirt.codePoint, 0xE670);
      expect(PhosphorRegular.arrowRight.codePoint, 0xE06C);
      expect(PhosphorRegular.caretRight.codePoint, 0xE13A);
      expect(PhosphorRegular.cloudRain.codePoint, 0xE1B4);
      expect(PhosphorRegular.cloudSnow.codePoint, 0xE1B8);
      expect(PhosphorRegular.washingMachine.codePoint, 0xEDE8);
      expect(PhosphorRegular.basket.codePoint, 0xE964);
      expect(PhosphorRegular.plus.codePoint, 0xE3D4);
      expect(PhosphorRegular.xCircle.codePoint, 0xE4F8);
    });

    test('Regular 默认 / Fill 强调：同名同码点、字体家族不同', () {
      for (final (regular, fill) in <(int, int)>[
        (PhosphorRegular.lock.codePoint, PhosphorFill.lock.codePoint),
        (PhosphorRegular.timer.codePoint, PhosphorFill.timer.codePoint),
        (PhosphorRegular.checkSquare.codePoint, PhosphorFill.checkSquare.codePoint),
        (PhosphorRegular.warning.codePoint, PhosphorFill.warning.codePoint),
        (PhosphorRegular.info.codePoint, PhosphorFill.info.codePoint),
        (PhosphorRegular.sun.codePoint, PhosphorFill.sun.codePoint),
        (PhosphorRegular.xCircle.codePoint, PhosphorFill.xCircle.codePoint),
      ]) {
        expect(fill, regular);
      }
      expect(PhosphorRegular.lock.fontFamily, 'PhosphorRegular');
      expect(PhosphorFill.lock.fontFamily, 'PhosphorFill');
      expect(PhosphorFill.xCircle.fontFamily, 'PhosphorFill');
      // fill 与 regular 是不同 IconData 实例（字体不同），不是同一常量。
      expect(identical(PhosphorRegular.lock, PhosphorFill.lock), isFalse);
    });

    test('生成表完整：Regular/Fill 各 103 条 static const IconData', () {
      final src = File('lib/app/icons/phosphor_icons.dart').readAsStringSync();
      final n = RegExp(r'static const IconData\s+\w+').allMatches(src).length;
      expect(n, 206);
      // 不得有运行时拼码点（release 树摇会失败）。
      expect(src.contains('IconData(0x'), isTrue);
      expect(src.contains('fontPackage:'), isFalse);
      // 两个字体家族名都有一份定义。
      expect(RegExp(r"static const String fontFamily = 'PhosphorRegular';").hasMatch(src), isTrue);
      expect(RegExp(r"static const String fontFamily = 'PhosphorFill';").hasMatch(src), isTrue);
    });

    test('全 App 不再引用 Material Icons.*（不混用两套）', () {
      final leftovers = <String>[];
      final dirs = Directory('lib').listSync(recursive: true);
      for (final e in dirs) {
        if (e is! File || !e.path.endsWith('.dart')) continue;
        final lines = e.readAsStringSync().split('\n');
        for (var i = 0; i < lines.length; i++) {
          // 去掉行注释后检查；生成表文件头注释里的 "Phosphor Icons." 不算。
          final code = lines[i].split('//').first;
          if (code.contains('Icons.')) {
            leftovers.add('${e.path}:${i + 1}: ${code.trim()}');
          }
        }
      }
      expect(leftovers, isEmpty, reason: 'lib/ 不应再出现 Material Icons.* 引用');
    });

    test('无三方图标包依赖（P1：只有本地字体资产 + const 表）', () {
      // 只看非注释行：注释/来源说明可以提到上游包名，依赖里不能出现。
      final raw = File('pubspec.yaml').readAsLinesSync();
      final pubspec = raw
          .map((l) => l.split('#').first)
          .where((l) => l.trim().isNotEmpty)
          .join('\n');
      expect(pubspec.contains('phosphor_flutter'), isFalse);
      expect(pubspec.contains('phosphor_icons'), isFalse);
      expect(pubspec.contains('phosphoricons_flutter'), isFalse);
      expect(pubspec.contains('family: PhosphorRegular'), isTrue);
      expect(pubspec.contains('family: PhosphorFill'), isTrue);
      expect(pubspec.contains('assets/fonts/Phosphor-Regular.ttf'), isTrue);
      expect(pubspec.contains('assets/fonts/Phosphor-Fill.ttf'), isTrue);
      expect(pubspec.contains('assets/fonts/Phosphor-LICENSE.txt'), isTrue);
      final libFiles = Directory('lib').listSync(recursive: true).whereType<File>();
      for (final f in libFiles) {
        if (!f.path.endsWith('.dart')) continue;
        final src = f.readAsStringSync();
        expect(src.contains('package:phosphor_flutter'), isFalse, reason: f.path);
        expect(src.contains('package:phosphor_icons'), isFalse, reason: f.path);
        expect(src.contains('package:phosphoricons_flutter'), isFalse, reason: f.path);
      }
    });

    test('字体资产与 MIT 许可随仓库提供（树摇前大小 ≈ 937,888 B）', () {
      final regular = File('assets/fonts/Phosphor-Regular.ttf');
      final fill = File('assets/fonts/Phosphor-Fill.ttf');
      final license = File('assets/fonts/Phosphor-LICENSE.txt');
      expect(regular.existsSync(), isTrue);
      expect(fill.existsSync(), isTrue);
      expect(license.existsSync(), isTrue);
      expect(regular.lengthSync(), 488636);
      expect(fill.lengthSync(), 449252);
      expect(regular.lengthSync() + fill.lengthSync(), 937888);
      final lic = license.readAsStringSync();
      expect(lic.contains('MIT License'), isTrue);
      expect(lic.contains('Phosphor'), isTrue);
      expect(lic.contains('Permission is hereby granted'), isTrue);
    });

    test('关键语义映射落地：键位/穿搭/天气/空态/徽标', () {
      // 防回退：这些是 W3 按语境拆分的关键落点（见 docs/ui/r23-icon-map.md）。
      expect(PhosphorRegular.coatHanger.codePoint, 0xE7FE); // 衣柜/外层
      expect(PhosphorRegular.tShirt.codePoint, 0xE670); // 今天穿什么/上身
      expect(PhosphorRegular.sun.codePoint, 0xE472); // 晴
      expect(PhosphorRegular.cloudSun.codePoint, 0xE540); // 多云
      expect(PhosphorRegular.cloud.codePoint, 0xE1AA); // 阴 / 兜底
      expect(PhosphorRegular.cloudFog.codePoint, 0xE53C); // 雾
      expect(PhosphorRegular.cloudLightning.codePoint, 0xE1B2); // 雷雨
      expect(PhosphorRegular.arrowRight.codePoint, 0xE06C); // EmptyState nextHint 箭头
      expect(PhosphorRegular.caretRight.codePoint, 0xE13A); // 列表行尾
      expect(PhosphorFill.xCircle.codePoint, 0xE4F8); // 危险/失败 SnackBar
    });
  });
}
