// R28 2B 自绘图标集（B 1.75px 圆头）验收测试：UnipageIcons 表 / 字体资产 / 迁移守卫。
//
// 期望数据是 R28 2A 设计输入（协作/r28-design/stage2/icons 的 icon-set.csv、
// icon-map.csv、svg/unipage-icons.json）的静态内联快照。本测试不读取协作/ 目录，
// 只读仓库内文件（lib/、pubspec.yaml、assets/fonts/、test/ 自身），因此可在 CI /
// 其他机器直接运行。设计输入若更新，请同步本文件（或重跑开发机脚本
// E:\dev\_tools\r28b\gen_test.py）。
//
// 分组：
//   A. 表 / 资产 / 映射：R28 2B 落地后即应全绿。
//   B. 收尾清理守卫：页面迁移 + 删除旧 Phosphor 后转绿。当前（迁移中）预期失败，
//      失败信息会列出待清理文件 / 未引用图标，供 lead 分派收尾。
//
// 注意：
//   * B“85 枚全部被引用”只扫 lib/；本测试里的 _runtimeIcons 静态映射不算页面引用。
//   * 本文件含旧名/旧表名的“禁用模式”字符串，替换脚本 replace_phosphor.py 因此把
//     test/unipage_icons_test.dart 与 test/phosphor_icons_test.dart 排除在替换之外。
//   * 旧测试 test/phosphor_icons_test.dart 按约定保持原样，不在本测试中判失败；
//     旧表删除后它必须被 lead 删除/替换（见收尾清单）。

import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:student_overview/app/icons/unipage_icons.dart';

// --------------------------------------------------------------------------- //
// 静态期望数据（来自 R28 2A 设计输入；测试不读协作目录）
// --------------------------------------------------------------------------- //

/// 85 个图标：targetName → 码位（icon-set.csv 的 targetName / suggestedCodepoint）。
/// 按名称排序；码位集合恰为 U+E100..U+E154。
const Map<String, int> _iconSet = <String, int>{
  'accessories': 0xE116,
  'activity': 0xE141,
  'alarm': 0xE127,
  'archive': 0xE131,
  'bag': 0xE117,
  'battery': 0xE140,
  'bell': 0xE133,
  'bellOff': 0xE134,
  'building': 0xE11F,
  'calendar': 0xE102,
  'calendarCheck': 0xE11A,
  'calendarPlus': 0xE119,
  'calendarWeek': 0xE11B,
  'calendarX': 0xE11C,
  'check': 0xE14A,
  'checkCircle': 0xE124,
  'checkSquare': 0xE123,
  'checks': 0xE125,
  'chevronDown': 0xE145,
  'chevronLeft': 0xE143,
  'chevronRight': 0xE144,
  'clock': 0xE11D,
  'close': 0xE146,
  'closeCircle': 0xE13F,
  'cloudy': 0xE107,
  'coffee': 0xE12C,
  'drag': 0xE149,
  'edit': 0xE14E,
  'flame': 0xE12D,
  'fog': 0xE10A,
  'graduationCap': 0xE11E,
  'handTap': 0xE138,
  'hanger': 0xE101,
  'hat': 0xE115,
  'help': 0xE13D,
  'home': 0xE100,
  'hoodie': 0xE111,
  'humidity': 0xE10F,
  'image': 0xE137,
  'info': 0xE13C,
  'key': 0xE135,
  'laundryBasket': 0xE12F,
  'lightbulb': 0xE136,
  'locate': 0xE132,
  'lock': 0xE151,
  'logout': 0xE13A,
  'mapPin': 0xE121,
  'minusCircle': 0xE153,
  'more': 0xE148,
  'mute': 0xE142,
  'pants': 0xE113,
  'partlyCloudy': 0xE106,
  'pause': 0xE12A,
  'play': 0xE129,
  'plus': 0xE147,
  'power': 0xE13B,
  'rain': 0xE108,
  'refresh': 0xE14C,
  'reset': 0xE14D,
  'sealCheck': 0xE139,
  'search': 0xE14B,
  'settings': 0xE104,
  'shirt': 0xE112,
  'skip': 0xE12B,
  'sliders': 0xE154,
  'sneaker': 0xE114,
  'snow': 0xE109,
  'sparkle': 0xE12E,
  'square': 0xE122,
  'sun': 0xE105,
  'swap': 0xE150,
  'target': 0xE128,
  'tasks': 0xE103,
  'thermometer': 0xE10E,
  'thunder': 0xE10B,
  'timer': 0xE126,
  'trash': 0xE14F,
  'tshirt': 0xE110,
  'unlock': 0xE152,
  'upload': 0xE120,
  'wardrobe': 0xE118,
  'warning': 0xE13E,
  'washingMachine': 0xE130,
  'weatherUnknown': 0xE10C,
  'wind': 0xE10D,
};

/// 同一批码位，按 unipage-icons.json 的 icons[] 顺序（码位升序）内联；
/// 用于断言 JSON 的 suggestedCodepoint 与 icon-set.csv / const 表一致。
const Map<String, int> _jsonCodepoints = <String, int>{
  'home': 0xE100,
  'hanger': 0xE101,
  'calendar': 0xE102,
  'tasks': 0xE103,
  'settings': 0xE104,
  'sun': 0xE105,
  'partlyCloudy': 0xE106,
  'cloudy': 0xE107,
  'rain': 0xE108,
  'snow': 0xE109,
  'fog': 0xE10A,
  'thunder': 0xE10B,
  'weatherUnknown': 0xE10C,
  'wind': 0xE10D,
  'thermometer': 0xE10E,
  'humidity': 0xE10F,
  'tshirt': 0xE110,
  'hoodie': 0xE111,
  'shirt': 0xE112,
  'pants': 0xE113,
  'sneaker': 0xE114,
  'hat': 0xE115,
  'accessories': 0xE116,
  'bag': 0xE117,
  'wardrobe': 0xE118,
  'calendarPlus': 0xE119,
  'calendarCheck': 0xE11A,
  'calendarWeek': 0xE11B,
  'calendarX': 0xE11C,
  'clock': 0xE11D,
  'graduationCap': 0xE11E,
  'building': 0xE11F,
  'upload': 0xE120,
  'mapPin': 0xE121,
  'square': 0xE122,
  'checkSquare': 0xE123,
  'checkCircle': 0xE124,
  'checks': 0xE125,
  'timer': 0xE126,
  'alarm': 0xE127,
  'target': 0xE128,
  'play': 0xE129,
  'pause': 0xE12A,
  'skip': 0xE12B,
  'coffee': 0xE12C,
  'flame': 0xE12D,
  'sparkle': 0xE12E,
  'laundryBasket': 0xE12F,
  'washingMachine': 0xE130,
  'archive': 0xE131,
  'locate': 0xE132,
  'bell': 0xE133,
  'bellOff': 0xE134,
  'key': 0xE135,
  'lightbulb': 0xE136,
  'image': 0xE137,
  'handTap': 0xE138,
  'sealCheck': 0xE139,
  'logout': 0xE13A,
  'power': 0xE13B,
  'info': 0xE13C,
  'help': 0xE13D,
  'warning': 0xE13E,
  'closeCircle': 0xE13F,
  'battery': 0xE140,
  'activity': 0xE141,
  'mute': 0xE142,
  'chevronLeft': 0xE143,
  'chevronRight': 0xE144,
  'chevronDown': 0xE145,
  'close': 0xE146,
  'plus': 0xE147,
  'more': 0xE148,
  'drag': 0xE149,
  'check': 0xE14A,
  'search': 0xE14B,
  'refresh': 0xE14C,
  'reset': 0xE14D,
  'edit': 0xE14E,
  'trash': 0xE14F,
  'swap': 0xE150,
  'lock': 0xE151,
  'unlock': 0xE152,
  'minusCircle': 0xE153,
  'sliders': 0xE154,
};

/// unipage-icons.json 的 9 组顺序与枚数（合计 85 枚；9 组 = 导航/天气/穿衣衣物/
/// 课表/待办/专注/洗护/设置/通用）。
const List<String> _groupOrder = <String>['nav', 'weather', 'clothing', 'schedule', 'todo', 'focus', 'care', 'settings', 'common'];
const Map<String, int> _groups = <String, int>{
  'nav': 5,
  'weather': 11,
  'clothing': 9,
  'schedule': 9,
  'todo': 4,
  'focus': 9,
  'care': 3,
  'settings': 17,
  'common': 18,
};

/// 103 个旧 Phosphor 名 → 新 Unipage 名（icon-map.csv；旧名排序）。
/// 103 个旧名落位到 81 个新图标；hat / accessories / bag / wardrobe 为纯新绘
/// （accessories 指眼镜，取代旧 scarf；scarf 不在旧表/映射中）。
const Map<String, String> _iconMap = <String, String>{
  'alarm': 'alarm',
  'archive': 'archive',
  'arrowCounterClockwise': 'reset',
  'arrowLeft': 'chevronLeft',
  'arrowRight': 'chevronRight',
  'arrowsClockwise': 'refresh',
  'arrowsLeftRight': 'swap',
  'basket': 'laundryBasket',
  'batteryCharging': 'battery',
  'bell': 'bell',
  'bellRinging': 'bell',
  'bellSlash': 'bellOff',
  'buildings': 'building',
  'calendar': 'calendar',
  'calendarBlank': 'calendar',
  'calendarCheck': 'calendarCheck',
  'calendarDot': 'calendarWeek',
  'calendarDots': 'calendarWeek',
  'calendarPlus': 'calendarPlus',
  'calendarX': 'calendarX',
  'caretDown': 'chevronDown',
  'caretLeft': 'chevronLeft',
  'caretRight': 'chevronRight',
  'caretUp': 'chevronDown',
  'check': 'check',
  'checkCircle': 'checkCircle',
  'checkSquare': 'checkSquare',
  'checks': 'checks',
  'clock': 'clock',
  'cloud': 'cloudy',
  'cloudFog': 'fog',
  'cloudLightning': 'thunder',
  'cloudRain': 'rain',
  'cloudSnow': 'snow',
  'cloudSun': 'partlyCloudy',
  'cloudX': 'weatherUnknown',
  'coatHanger': 'hanger',
  'coffee': 'coffee',
  'crosshair': 'locate',
  'dotsSixVertical': 'drag',
  'dotsThree': 'more',
  'drop': 'humidity',
  'fileArrowUp': 'upload',
  'fire': 'flame',
  'gear': 'settings',
  'graduationCap': 'graduationCap',
  'handTap': 'handTap',
  'hoodie': 'hoodie',
  'hourglassLow': 'timer',
  'house': 'home',
  'images': 'image',
  'info': 'info',
  'key': 'key',
  'lightbulb': 'lightbulb',
  'listBullets': 'tasks',
  'listChecks': 'tasks',
  'listDashes': 'tasks',
  'listPlus': 'tasks',
  'lock': 'lock',
  'lockOpen': 'unlock',
  'lockSimple': 'lock',
  'magnifyingGlass': 'search',
  'mapPin': 'mapPin',
  'minusCircle': 'minusCircle',
  'package': 'archive',
  'pants': 'pants',
  'pause': 'pause',
  'pauseCircle': 'pause',
  'pencilSimple': 'edit',
  'personSimpleRun': 'activity',
  'play': 'play',
  'playCircle': 'play',
  'plugsConnected': 'key',
  'plus': 'plus',
  'plusCircle': 'plus',
  'power': 'power',
  'question': 'help',
  'sealCheck': 'sealCheck',
  'shirtFolded': 'shirt',
  'signOut': 'logout',
  'skipForward': 'skip',
  'slidersHorizontal': 'sliders',
  'sneaker': 'sneaker',
  'snowflake': 'snow',
  'sparkle': 'sparkle',
  'speakerSlash': 'mute',
  'square': 'square',
  'sun': 'sun',
  'tShirt': 'tshirt',
  'target': 'target',
  'thermometer': 'thermometer',
  'thermometerCold': 'thermometer',
  'timer': 'timer',
  'trash': 'trash',
  'tray': 'laundryBasket',
  'uploadSimple': 'upload',
  'warning': 'warning',
  'warningCircle': 'warning',
  'washingMachine': 'washingMachine',
  'watch': 'timer',
  'wind': 'wind',
  'x': 'close',
  'xCircle': 'closeCircle',
};

/// icon-set.csv 的 replacesPhosphor 展开（旧名 → targetName），应恰为 103 条且与
/// icon-map.csv 逐项一致；用于确认两处设计输入没有漂移。
const Map<String, String> _replaces = <String, String>{
  'alarm': 'alarm',
  'archive': 'archive',
  'arrowCounterClockwise': 'reset',
  'arrowLeft': 'chevronLeft',
  'arrowRight': 'chevronRight',
  'arrowsClockwise': 'refresh',
  'arrowsLeftRight': 'swap',
  'basket': 'laundryBasket',
  'batteryCharging': 'battery',
  'bell': 'bell',
  'bellRinging': 'bell',
  'bellSlash': 'bellOff',
  'buildings': 'building',
  'calendar': 'calendar',
  'calendarBlank': 'calendar',
  'calendarCheck': 'calendarCheck',
  'calendarDot': 'calendarWeek',
  'calendarDots': 'calendarWeek',
  'calendarPlus': 'calendarPlus',
  'calendarX': 'calendarX',
  'caretDown': 'chevronDown',
  'caretLeft': 'chevronLeft',
  'caretRight': 'chevronRight',
  'caretUp': 'chevronDown',
  'check': 'check',
  'checkCircle': 'checkCircle',
  'checkSquare': 'checkSquare',
  'checks': 'checks',
  'clock': 'clock',
  'cloud': 'cloudy',
  'cloudFog': 'fog',
  'cloudLightning': 'thunder',
  'cloudRain': 'rain',
  'cloudSnow': 'snow',
  'cloudSun': 'partlyCloudy',
  'cloudX': 'weatherUnknown',
  'coatHanger': 'hanger',
  'coffee': 'coffee',
  'crosshair': 'locate',
  'dotsSixVertical': 'drag',
  'dotsThree': 'more',
  'drop': 'humidity',
  'fileArrowUp': 'upload',
  'fire': 'flame',
  'gear': 'settings',
  'graduationCap': 'graduationCap',
  'handTap': 'handTap',
  'hoodie': 'hoodie',
  'hourglassLow': 'timer',
  'house': 'home',
  'images': 'image',
  'info': 'info',
  'key': 'key',
  'lightbulb': 'lightbulb',
  'listBullets': 'tasks',
  'listChecks': 'tasks',
  'listDashes': 'tasks',
  'listPlus': 'tasks',
  'lock': 'lock',
  'lockOpen': 'unlock',
  'lockSimple': 'lock',
  'magnifyingGlass': 'search',
  'mapPin': 'mapPin',
  'minusCircle': 'minusCircle',
  'package': 'archive',
  'pants': 'pants',
  'pause': 'pause',
  'pauseCircle': 'pause',
  'pencilSimple': 'edit',
  'personSimpleRun': 'activity',
  'play': 'play',
  'playCircle': 'play',
  'plugsConnected': 'key',
  'plus': 'plus',
  'plusCircle': 'plus',
  'power': 'power',
  'question': 'help',
  'sealCheck': 'sealCheck',
  'shirtFolded': 'shirt',
  'signOut': 'logout',
  'skipForward': 'skip',
  'slidersHorizontal': 'sliders',
  'sneaker': 'sneaker',
  'snowflake': 'snow',
  'sparkle': 'sparkle',
  'speakerSlash': 'mute',
  'square': 'square',
  'sun': 'sun',
  'tShirt': 'tshirt',
  'target': 'target',
  'thermometer': 'thermometer',
  'thermometerCold': 'thermometer',
  'timer': 'timer',
  'trash': 'trash',
  'tray': 'laundryBasket',
  'uploadSimple': 'upload',
  'warning': 'warning',
  'warningCircle': 'warning',
  'washingMachine': 'washingMachine',
  'watch': 'timer',
  'wind': 'wind',
  'x': 'close',
  'xCircle': 'closeCircle',
};

/// 关键语义映射样例（均按 icon-map.csv 实际值）。CSV 中没有 shoppingBag（旧表也
/// 没有），因此不写 shoppingBag 断言。
const Map<String, String> _mappingSamples = <String, String>{
  'sun': 'sun',
  'cloudRain': 'rain',
  'coatHanger': 'hanger',
  'arrowLeft': 'chevronLeft',
  'caretLeft': 'chevronLeft',
  'dotsThree': 'more',
  'gear': 'settings',
  'tShirt': 'tshirt',
  'basket': 'laundryBasket',
  'xCircle': 'closeCircle',
  'bellRinging': 'bell',
  'plusCircle': 'plus',
  'listChecks': 'tasks',
  'lockSimple': 'lock',
  'arrowCounterClockwise': 'reset',
  'arrowsClockwise': 'refresh',
  'cloudSnow': 'snow',
  'thermometerCold': 'thermometer',
  'fileArrowUp': 'upload',
  'calendarDot': 'calendarWeek',
  'warningCircle': 'warning',
};

/// 运行时读取全部 85 个 const 成员：验证 codePoint / fontFamily /
/// matchTextDirection 的真实值，而不只是源码文本。按名称排序。
final Map<String, IconData> _runtimeIcons = <String, IconData>{
  'accessories': UnipageIcons.accessories,
  'activity': UnipageIcons.activity,
  'alarm': UnipageIcons.alarm,
  'archive': UnipageIcons.archive,
  'bag': UnipageIcons.bag,
  'battery': UnipageIcons.battery,
  'bell': UnipageIcons.bell,
  'bellOff': UnipageIcons.bellOff,
  'building': UnipageIcons.building,
  'calendar': UnipageIcons.calendar,
  'calendarCheck': UnipageIcons.calendarCheck,
  'calendarPlus': UnipageIcons.calendarPlus,
  'calendarWeek': UnipageIcons.calendarWeek,
  'calendarX': UnipageIcons.calendarX,
  'check': UnipageIcons.check,
  'checkCircle': UnipageIcons.checkCircle,
  'checkSquare': UnipageIcons.checkSquare,
  'checks': UnipageIcons.checks,
  'chevronDown': UnipageIcons.chevronDown,
  'chevronLeft': UnipageIcons.chevronLeft,
  'chevronRight': UnipageIcons.chevronRight,
  'clock': UnipageIcons.clock,
  'close': UnipageIcons.close,
  'closeCircle': UnipageIcons.closeCircle,
  'cloudy': UnipageIcons.cloudy,
  'coffee': UnipageIcons.coffee,
  'drag': UnipageIcons.drag,
  'edit': UnipageIcons.edit,
  'flame': UnipageIcons.flame,
  'fog': UnipageIcons.fog,
  'graduationCap': UnipageIcons.graduationCap,
  'handTap': UnipageIcons.handTap,
  'hanger': UnipageIcons.hanger,
  'hat': UnipageIcons.hat,
  'help': UnipageIcons.help,
  'home': UnipageIcons.home,
  'hoodie': UnipageIcons.hoodie,
  'humidity': UnipageIcons.humidity,
  'image': UnipageIcons.image,
  'info': UnipageIcons.info,
  'key': UnipageIcons.key,
  'laundryBasket': UnipageIcons.laundryBasket,
  'lightbulb': UnipageIcons.lightbulb,
  'locate': UnipageIcons.locate,
  'lock': UnipageIcons.lock,
  'logout': UnipageIcons.logout,
  'mapPin': UnipageIcons.mapPin,
  'minusCircle': UnipageIcons.minusCircle,
  'more': UnipageIcons.more,
  'mute': UnipageIcons.mute,
  'pants': UnipageIcons.pants,
  'partlyCloudy': UnipageIcons.partlyCloudy,
  'pause': UnipageIcons.pause,
  'play': UnipageIcons.play,
  'plus': UnipageIcons.plus,
  'power': UnipageIcons.power,
  'rain': UnipageIcons.rain,
  'refresh': UnipageIcons.refresh,
  'reset': UnipageIcons.reset,
  'sealCheck': UnipageIcons.sealCheck,
  'search': UnipageIcons.search,
  'settings': UnipageIcons.settings,
  'shirt': UnipageIcons.shirt,
  'skip': UnipageIcons.skip,
  'sliders': UnipageIcons.sliders,
  'sneaker': UnipageIcons.sneaker,
  'snow': UnipageIcons.snow,
  'sparkle': UnipageIcons.sparkle,
  'square': UnipageIcons.square,
  'sun': UnipageIcons.sun,
  'swap': UnipageIcons.swap,
  'target': UnipageIcons.target,
  'tasks': UnipageIcons.tasks,
  'thermometer': UnipageIcons.thermometer,
  'thunder': UnipageIcons.thunder,
  'timer': UnipageIcons.timer,
  'trash': UnipageIcons.trash,
  'tshirt': UnipageIcons.tshirt,
  'unlock': UnipageIcons.unlock,
  'upload': UnipageIcons.upload,
  'wardrobe': UnipageIcons.wardrobe,
  'warning': UnipageIcons.warning,
  'washingMachine': UnipageIcons.washingMachine,
  'weatherUnknown': UnipageIcons.weatherUnknown,
  'wind': UnipageIcons.wind,
};

// --------------------------------------------------------------------------- //
// 扫描 / 输出辅助
// --------------------------------------------------------------------------- //

/// 去掉 Dart 行注释（`//` 起），保留字符串字面量里的 `//`（如 URL）。
String _stripLineComment(String line) {
  var inSingle = false;
  var inDouble = false;
  var escaped = false;
  for (var i = 0; i < line.length; i++) {
    final ch = line[i];
    if (escaped) {
      escaped = false;
      continue;
    }
    if (ch == '\\') {
      escaped = true;
      continue;
    }
    if (inSingle) {
      if (ch == "'") inSingle = false;
      continue;
    }
    if (inDouble) {
      if (ch == '"') inDouble = false;
      continue;
    }
    if (ch == "'") {
      inSingle = true;
      continue;
    }
    if (ch == '"') {
      inDouble = true;
      continue;
    }
    if (ch == '/' && i + 1 < line.length && line[i + 1] == '/') {
      return line.substring(0, i);
    }
  }
  return line;
}

typedef _Hit = ({String path, int line, String raw, String code});

/// 递归扫描目录下的 .dart 文件，逐行返回（相对路径、行号、原文、去注释后代码）。
/// 路径统一用 `/`，便于跨平台输出；exclude 用仓库相对路径。
List<_Hit> _scanDart(String dir, {Set<String> exclude = const <String>{}}) {
  final base = Directory(dir);
  final out = <_Hit>[];
  if (!base.existsSync()) return out;
  final files = base
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'))
      .toList()
    ..sort((a, b) => a.path.compareTo(b.path));
  for (final f in files) {
    final rel = f.path.replaceAll('\\', '/');
    if (exclude.contains(rel)) continue;
    final lines = f.readAsStringSync().split('\n');
    for (var i = 0; i < lines.length; i++) {
      out.add((
        path: rel,
        line: i + 1,
        raw: lines[i],
        code: _stripLineComment(lines[i]).trim(),
      ));
    }
  }
  return out;
}

/// 命中列表 → “每文件计数 + 样例（文件:行: 代码）”，用于失败 reason。
String _summarizeHits(List<_Hit> hits, {int examples = 12}) {
  if (hits.isEmpty) return '（无）';
  final byFile = <String, int>{};
  for (final h in hits) {
    byFile[h.path] = (byFile[h.path] ?? 0) + 1;
  }
  final counts = byFile.entries.toList()..sort((a, b) => a.key.compareTo(b.key));
  final sb = StringBuffer('共 ${hits.length} 处 / ${byFile.length} 个文件：');
  sb.write(counts.map((e) => '${e.key}(${e.value})').join('，'));
  sb.write('\n样例：');
  for (final h in hits.take(examples)) {
    final shown = h.code.isEmpty ? h.raw.trim() : h.code;
    sb.write('\n  ${h.path}:${h.line}: $shown');
  }
  if (hits.length > examples) {
    sb.write('\n  … 另有 ${hits.length - examples} 处');
  }
  return sb.toString();
}

/// 两个 map 的差异摘要（缺失 / 多出 / 值不符），用于失败 reason。
String _diffMap(Map<String, Object?> actual, Map<String, Object?> expected) {
  final missing = expected.keys.where((k) => !actual.containsKey(k)).toList()..sort();
  final extra = actual.keys.where((k) => !expected.containsKey(k)).toList()..sort();
  final wrong = expected.keys
      .where((k) => actual.containsKey(k) && actual[k] != expected[k])
      .map((k) => '$k(实际=${actual[k]}，期望=${expected[k]})')
      .toList()
    ..sort();
  return '缺 ${missing.length}${missing.isEmpty ? '' : ' [$missing]'}；'
      '多 ${extra.length}${extra.isEmpty ? '' : ' [$extra]'}；'
      '值不符 ${wrong.length}${wrong.isEmpty ? '' : ' [$wrong]'}';
}

/// `static const IconData NAME = IconData(0xE1xx, fontFamily: fontFamily,
/// matchTextDirection: true);` 的严格形式（去注释、trim 后整行匹配）。
final RegExp _iconDeclRe = RegExp(
  r'^static const IconData\s+([A-Za-z_][A-Za-z0-9_]*)\s*=\s*IconData\((0x[0-9A-Fa-f]+),\s*fontFamily:\s*fontFamily,\s*matchTextDirection:\s*true\);$',
);

// --------------------------------------------------------------------------- //
// 测试
// --------------------------------------------------------------------------- //
void main() {
  group('A. UnipageIcons 表 / 映射 / 资产（R28 2B 本阶段应全绿）', () {
    test('const 表：85 个 static const IconData，名称/码位/家族/方向逐一正确', () {
      final src = File('lib/app/icons/unipage_icons.dart').readAsStringSync();
      final lines = src.split('\n');
      final bad = <String>[];
      final parsed = <String, int>{};
      final order = <String>[];
      for (var i = 0; i < lines.length; i++) {
        final code = _stripLineComment(lines[i]).trim();
        if (!code.contains('IconData(')) continue;
        final m = _iconDeclRe.firstMatch(code);
        if (m == null) {
          bad.add('unipage_icons.dart:${i + 1}: $code');
          continue;
        }
        final name = m.group(1)!;
        final cp = int.parse(m.group(2)!.substring(2), radix: 16);
        if (parsed.containsKey(name)) {
          bad.add('unipage_icons.dart:${i + 1}: 重复定义 $name');
        }
        parsed[name] = cp;
        order.add(name);
      }
      expect(
        bad,
        isEmpty,
        reason: 'unipage_icons.dart 只允许 `static const IconData <name> = '
            'IconData(0xE1xx, fontFamily: fontFamily, matchTextDirection: true);`；'
            '禁止运行时 IconData / 动态表：\n${bad.join('\n')}',
      );
      final declCount = RegExp(r'static const IconData\s+[A-Za-z_][A-Za-z0-9_]*').allMatches(src).length;
      expect(declCount, 85, reason: '应有 85 个 `static const IconData` 定义，实际 $declCount');
      expect(parsed.length, 85, reason: '解析到的 IconData 常量数应为 85，实际 ${parsed.length}');
      expect(
        order,
        equals(<String>[...order]..sort()),
        reason: '85 个常量必须按名称字母排序；当前顺序：$order',
      );
      expect(
        RegExp(r'@staticIconProvider\s*\nabstract final class UnipageIcons\s*\{').hasMatch(src),
        isTrue,
        reason: '缺少 `@staticIconProvider` + `abstract final class UnipageIcons {`',
      );
      expect(
        RegExp(r"static const String fontFamily = 'UnipageIcons';").hasMatch(src),
        isTrue,
        reason: "缺少 `static const String fontFamily = 'UnipageIcons';`",
      );
      expect(UnipageIcons.fontFamily, 'UnipageIcons');
      expect(
        parsed,
        equals(_iconSet),
        reason: '源码声明的名称/码位与 icon-set.csv 期望不一致：${_diffMap(parsed, _iconSet)}',
      );

      // 运行时值：85 个成员全部存在、码位/家族/方向正确、码位唯一且恰为范围。
      expect(
        _runtimeIcons.keys.toSet(),
        equals(_iconSet.keys.toSet()),
        reason: '运行时 const 成员与期望 85 名不一致：'
            '${_diffMap(_runtimeIcons.map((k, v) => MapEntry(k, v.codePoint)), _iconSet)}',
      );
      final problems = <String>[];
      final seen = <int, String>{};
      for (final e in _iconSet.entries) {
        final icon = _runtimeIcons[e.key];
        if (icon == null) {
          problems.add('${e.key}: 运行时表缺失');
          continue;
        }
        final hex = '0x${icon.codePoint.toRadixString(16).toUpperCase()}';
        if (icon.fontFamily != 'UnipageIcons') {
          problems.add('${e.key}: fontFamily=${icon.fontFamily}，期望 UnipageIcons');
        }
        if (icon.codePoint != e.value) {
          problems.add('${e.key}: codePoint=$hex，期望 0x${e.value.toRadixString(16).toUpperCase()}');
        }
        if (!icon.matchTextDirection) {
          problems.add('${e.key}: matchTextDirection=false');
        }
        final dup = seen[icon.codePoint];
        if (dup != null) {
          problems.add('${e.key}: 码位 $hex 与 $dup 重复');
        }
        seen[icon.codePoint] = e.key;
      }
      expect(problems, isEmpty, reason: 'const 成员运行时值有误：\n${problems.join('\n')}');

      final actualCps = seen.keys.toList()..sort();
      final expectedCps = <int>[for (var cp = 0xE100; cp <= 0xE154; cp++) cp];
      expect(
        actualCps,
        equals(expectedCps),
        reason: '85 个码位必须唯一且恰为 U+E100..U+E154；实际 ${actualCps.length} 个：'
            '${actualCps.map((c) => '0x${c.toRadixString(16).toUpperCase()}').join(', ')}',
      );
    });

    test('@staticIconProvider 约束：类体只含 static const 成员（无 all 列表/方法/静态可变）', () {
      final src = File('lib/app/icons/unipage_icons.dart').readAsStringSync();
      final lines = src.split('\n');
      final classIdx = lines.indexWhere((l) => l.contains('abstract final class UnipageIcons'));
      expect(classIdx, isNonNegative, reason: '未找到 `abstract final class UnipageIcons`');
      expect(lines[classIdx].trim().endsWith('{'), isTrue, reason: '类声明行应以 `{` 结尾');
      final violations = <String>[];
      var closed = false;
      for (var i = classIdx + 1; i < lines.length; i++) {
        final code = _stripLineComment(lines[i]).trim();
        if (code.isEmpty) continue;
        if (code == '}') {
          closed = true;
          break;
        }
        final isFontFamily = RegExp(r"^static const String fontFamily = 'UnipageIcons';$").hasMatch(code);
        if (!isFontFamily && !_iconDeclRe.hasMatch(code)) {
          violations.add('unipage_icons.dart:${i + 1}: $code');
        }
      }
      expect(closed, isTrue, reason: '未找到 UnipageIcons 类的结束 `}`');
      expect(
        violations,
        isEmpty,
        reason: '@staticIconProvider 类只允许 static const 成员（fontFamily + 85 个 IconData）；'
            '以下成员需移出（不要加 all 列表 / 方法 / static final）：\n${violations.join('\n')}',
      );
    });

    test('icon-set.csv / unipage-icons.json：85 名、85 码位（U+E100..U+E154）、9 组', () {
      expect(_iconSet.length, 85, reason: 'targetName 数应为 85，实际 ${_iconSet.length}');
      final badNames = _iconSet.keys.where((n) => !RegExp(r'^[a-z][A-Za-z0-9]*$').hasMatch(n)).toList();
      expect(badNames, isEmpty, reason: 'targetName 应为 lowerCamelCase 且为合法 PostScript 名：$badNames');

      final actualCps = _iconSet.values.toList()..sort();
      final expectedCps = <int>[for (var cp = 0xE100; cp <= 0xE154; cp++) cp];
      expect(
        actualCps,
        equals(expectedCps),
        reason: 'icon-set.csv 码位应恰为 U+E100..U+E154 且不重复；实际 ${actualCps.length} 个',
      );

      expect(_jsonCodepoints.length, 85, reason: 'unipage-icons.json 应有 85 个 suggestedCodepoint');
      expect(
        _jsonCodepoints,
        equals(_iconSet),
        reason: 'unipage-icons.json 的 suggestedCodepoint 与 icon-set.csv 不一致：${_diffMap(_jsonCodepoints, _iconSet)}',
      );
      expect(_jsonCodepoints.keys.first, 'home', reason: 'JSON 应按码位升序：home 为 U+E100');
      expect(_jsonCodepoints.keys.last, 'sliders', reason: 'JSON 应按码位升序：sliders 为 U+E154');

      // 9 组：顺序 + 枚数（85 枚 / 9 组）。
      expect(
        _groupOrder,
        equals(<String>['nav', 'weather', 'clothing', 'schedule', 'todo', 'focus', 'care', 'settings', 'common']),
        reason: '组顺序应与 unipage-icons.json 一致（9 组）',
      );
      expect(_groups.length, 9, reason: '分组数应为 9，实际 ${_groups.length}');
      expect(_groups.keys.toSet(), equals(_groupOrder.toSet()), reason: '分组计数与组顺序的 key 不一致');
      final sum = _groups.values.fold<int>(0, (a, b) => a + b);
      expect(sum, 85, reason: '9 组枚数合计应为 85，实际 $sum');
      expect(_groups.values.every((n) => n > 0), isTrue, reason: '存在空分组：$_groups');
    });

    test('icon-map.csv：103 个旧 Phosphor 名全部有目标（0 缺项），与 replacesPhosphor 一致', () {
      expect(_iconMap.length, 103, reason: 'icon-map.csv 应有 103 个旧名，实际 ${_iconMap.length}');
      final badOld = _iconMap.keys.where((k) => !RegExp(r'^[a-z][A-Za-z0-9]*$').hasMatch(k)).toList();
      expect(badOld, isEmpty, reason: 'phosphorName 应为 lowerCamelCase：$badOld');

      final missingTargets = <String>[];
      for (final e in _iconMap.entries) {
        if (!_iconSet.containsKey(e.value) || _runtimeIcons[e.value] == null) {
          missingTargets.add('${e.key} -> ${e.value}');
        }
      }
      expect(
        missingTargets,
        isEmpty,
        reason: 'icon-map.csv 中有 ${missingTargets.length} 个目标不在 const 表：\n${missingTargets.join('\n')}',
      );

      final mappedTargets = _iconMap.values.toSet();
      expect(
        mappedTargets.length,
        81,
        reason: '103 个旧名应落位到 81 个新图标（另有 4 个纯新绘 = 85），实际 ${mappedTargets.length}',
      );
      final newOnly = _iconSet.keys.toSet().difference(mappedTargets).toList()..sort();
      expect(
        newOnly,
        equals(<String>['accessories', 'bag', 'hat', 'wardrobe']),
        reason: '无旧映射的新图标应恰为 accessories/bag/hat/wardrobe（accessories=眼镜，取代 scarf；'
            'scarf 不在旧表/映射中），实际 $newOnly',
      );

      expect(_replaces.length, 103, reason: 'icon-set.csv replacesPhosphor 展开应为 103 条，实际 ${_replaces.length}');
      expect(
        _replaces,
        equals(_iconMap),
        reason: 'icon-set.csv 的 replacesPhosphor 与 icon-map.csv 不一致：${_diffMap(_replaces, _iconMap)}',
      );
    });

    test('映射样例：关键旧名按 icon-map.csv 落位（21 条：箭头/天气/穿搭/状态/设置）', () {
      final wrong = <String>[];
      for (final e in _mappingSamples.entries) {
        final actual = _iconMap[e.key];
        if (actual != e.value) {
          wrong.add('${e.key}: 实际=${actual ?? '（无映射）'}，期望=${e.value}');
        }
      }
      expect(_mappingSamples.length, 21, reason: '映射样例数应为 21');
      expect(wrong, isEmpty, reason: '关键映射样例不符：\n${wrong.join('\n')}');
    });

    test('icon-map.csv 103 行逐行解析：每个 unipageName 都是 const 表中的有效成员', () {
      final unresolved = <String>[];
      for (final e in _iconMap.entries) {
        final icon = _runtimeIcons[e.value];
        if (icon == null) {
          unresolved.add('${e.key} -> ${e.value}（const 表缺失）');
        } else if (icon.fontFamily != 'UnipageIcons') {
          unresolved.add('${e.key} -> ${e.value}（fontFamily=${icon.fontFamily}）');
        }
      }
      expect(
        unresolved,
        isEmpty,
        reason: 'icon-map.csv 有 ${unresolved.length} 行无法落到有效的 UnipageIcons 常量：\n${unresolved.join('\n')}',
      );
      expect(_iconMap.length, 103);
    });

    test('新资产：UnipageIcons.ttf（TrueType）与 LICENSE 存在、非空；许可证声明自绘原创且无第三方数据', () {
      final ttf = File('assets/fonts/UnipageIcons.ttf');
      expect(ttf.existsSync(), isTrue, reason: '缺少 assets/fonts/UnipageIcons.ttf（用 E:\\dev\\_tools\\r28b\\gen_icons.py 生成）');
      final bytes = ttf.readAsBytesSync();
      expect(bytes.length, greaterThan(5000), reason: 'TTF 过小（${bytes.length} B），疑似生成失败');
      expect(bytes.length, lessThan(300000), reason: 'TTF 异常大（${bytes.length} B），疑似把其它字体并进来了');
      expect(
        bytes.sublist(0, 4),
        equals(<int>[0, 1, 0, 0]),
        reason: 'TTF 魔数应为 0x00010000（TrueType）；实际 ${bytes.sublist(0, 4)}',
      );

      final licenseFile = File('assets/fonts/UnipageIcons-LICENSE.txt');
      expect(licenseFile.existsSync(), isTrue, reason: '缺少 assets/fonts/UnipageIcons-LICENSE.txt');
      final lic = licenseFile.readAsStringSync();
      for (final needle in <String>[
        'UnipageIcons',
        '自绘',
        '原创',
        'R28 2A',
        'stage2/icons/svg/B',
        '1.75',
        'gen_icons.py',
        '不包含',
        '第三方',
        '随 App',
      ]) {
        expect(lic.contains(needle), isTrue, reason: 'UnipageIcons-LICENSE.txt 缺少关键声明：`$needle`');
      }
      expect(lic.length, greaterThan(500), reason: '许可证内容过短（${lic.length} 字符）');
    });

    test('pubspec.yaml：非注释行已声明 UnipageIcons 字体（weight 400）与 Unipage LICENSE 资产', () {
      final lines = File('pubspec.yaml').readAsLinesSync();
      final nonComment = lines.map((l) => l.split('#').first).join('\n');
      expect(nonComment.contains('family: UnipageIcons'), isTrue, reason: 'pubspec flutter.fonts 缺 family: UnipageIcons');
      expect(
        nonComment.contains('assets/fonts/UnipageIcons.ttf'),
        isTrue,
        reason: 'pubspec 缺 assets/fonts/UnipageIcons.ttf',
      );
      expect(
        nonComment.contains('assets/fonts/UnipageIcons-LICENSE.txt'),
        isTrue,
        reason: 'pubspec flutter.assets 缺 assets/fonts/UnipageIcons-LICENSE.txt',
      );
      final block = RegExp(
        r'-\s+family:\s*UnipageIcons\s*\n\s*fonts:\s*\n\s*-\s+asset:\s+assets/fonts/UnipageIcons\.ttf\s*\n\s*weight:\s+400',
      );
      expect(
        block.hasMatch(nonComment),
        isTrue,
        reason: 'pubspec 的 UnipageIcons 声明不完整（需 family + fonts + asset UnipageIcons.ttf + weight 400，且未被注释）：\n'
            '${lines.where((l) => l.contains('Unipage')).join('\n')}',
      );
      expect(
        RegExp(r'^\s*-\s+assets/fonts/UnipageIcons-LICENSE\.txt\s*$', multiLine: true).hasMatch(nonComment),
        isTrue,
        reason: 'pubspec flutter.assets 应以列表项声明 UnipageIcons-LICENSE.txt',
      );
    });
  });

  group('B. 收尾清理守卫（页面迁移 / 删除旧 Phosphor 后转绿）', () {
    test('pubspec.yaml：非注释行已无 Phosphor 字体/旧许可/三方图标包', () {
      final lines = File('pubspec.yaml').readAsLinesSync();
      final nonCommentLines = <int, String>{};
      for (var i = 0; i < lines.length; i++) {
        nonCommentLines[i + 1] = lines[i].split('#').first;
      }
      final forbidden = <String>[
        'PhosphorRegular',
        'PhosphorFill',
        'Phosphor-Regular.ttf',
        'Phosphor-Fill.ttf',
        'Phosphor-LICENSE',
        'phosphor_flutter',
        'phosphor_icons',
        'phosphoricons_flutter',
      ];
      final hits = <String>[];
      for (final token in forbidden) {
        for (final e in nonCommentLines.entries) {
          if (e.value.contains(token)) {
            hits.add('$token → pubspec.yaml:${e.key}: ${lines[e.key - 1].trim()}');
          }
        }
      }
      expect(
        hits,
        isEmpty,
        reason: 'pubspec 非注释行仍含 ${hits.length} 项收尾待删内容（页面迁移后由 replace_phosphor.py --cleanup 清理）：\n'
            '${hits.join('\n')}',
      );
    });

    test('旧 Phosphor 资产 / 旧表已删除（Unipage 资产保留）', () {
      const legacy = <String>[
        'assets/fonts/Phosphor-Regular.ttf',
        'assets/fonts/Phosphor-Fill.ttf',
        'assets/fonts/Phosphor-LICENSE.txt',
        'lib/app/icons/phosphor_icons.dart',
      ];
      final present = <String>[];
      for (final rel in legacy) {
        final f = File(rel);
        if (f.existsSync()) present.add('$rel（${f.lengthSync()} B）');
      }
      expect(
        present,
        isEmpty,
        reason: '收尾阶段需删除以下旧 Phosphor 文件（当前 ${present.length} 个仍在）：\n${present.join('\n')}',
      );
      for (final rel in <String>[
        'assets/fonts/UnipageIcons.ttf',
        'assets/fonts/UnipageIcons-LICENSE.txt',
        'lib/app/icons/unipage_icons.dart',
      ]) {
        expect(File(rel).existsSync(), isTrue, reason: 'Unipage 新资产缺失：$rel');
      }
    });

    test('lib/ 去行注释后：无 PhosphorRegular/Fill、无 phosphor_icons.dart、无 Material Icons.*、无 package:phosphor', () {
      final patterns = <RegExp>[
        RegExp(r'\bPhosphor(?:Regular|Fill)\b'),
        RegExp(r'phosphor_icons\.dart'),
        RegExp(r'(?<![A-Za-z0-9_])Icons\.'),
        RegExp(r'package:phosphor'),
      ];
      final hits = <_Hit>[];
      for (final h in _scanDart('lib')) {
        if (h.code.isEmpty) continue;
        for (final re in patterns) {
          if (re.hasMatch(h.code)) {
            hits.add(h);
            break;
          }
        }
      }
      expect(
        hits.length,
        0,
        reason: 'lib/ 仍有 ${hits.length} 处旧图标引用（应全部改为 UnipageIcons.* / unipage_icons.dart；'
            '收尾脚本：E:\\dev\\_tools\\r28b\\replace_phosphor.py）：\n${_summarizeHits(hits)}',
      );
    });

    test('lib/ 中 IconData( 只允许出现在 unipage_icons.dart，且全部为 static const 0x 形式（无运行时 IconData）', () {
      const tableRel = 'lib/app/icons/unipage_icons.dart';
      final outside = <_Hit>[];
      final badInTable = <String>[];
      var tableIconDataCount = 0;
      for (final h in _scanDart('lib')) {
        if (!h.code.contains('IconData(')) continue;
        if (h.path == tableRel) {
          tableIconDataCount += RegExp(r'IconData\(').allMatches(h.code).length;
          if (!_iconDeclRe.hasMatch(h.code)) {
            badInTable.add('${h.path}:${h.line}: ${h.code}');
          }
        } else {
          outside.add(h);
        }
      }
      expect(
        badInTable,
        isEmpty,
        reason: 'unipage_icons.dart 出现非 `static const IconData(0x...)` 形式的 IconData(：\n${badInTable.join('\n')}',
      );
      expect(
        outside.length,
        0,
        reason: 'lib/ 中只有 lib/app/icons/unipage_icons.dart 允许出现 IconData(（全部为 const 表）；'
            '以下文件仍含 IconData(（旧 Phosphor 表需删除；页面不得运行时构造 IconData）：\n${_summarizeHits(outside)}',
      );
      expect(
        tableIconDataCount,
        85,
        reason: 'unipage_icons.dart 应恰有 85 处 IconData(（85 个 static const），实际 $tableIconDataCount',
      );
    });

    test('85 枚图标全部在 lib/（除 unipage_icons.dart）至少被引用一次 UnipageIcons.<name>（release 树摇保活）', () {
      const tableRel = 'lib/app/icons/unipage_icons.dart';
      final refRe = RegExp(r'\bUnipageIcons\.([A-Za-z_][A-Za-z0-9_]*)');
      final referenced = <String>{};
      for (final h in _scanDart('lib', exclude: const <String>{tableRel})) {
        if (h.code.isEmpty) continue;
        for (final m in refRe.allMatches(h.code)) {
          referenced.add(m.group(1)!);
        }
      }
      final allowed = <String>{..._iconSet.keys, 'fontFamily'};
      final unknown = referenced.where((n) => !allowed.contains(n)).toList()..sort();
      expect(
        unknown,
        isEmpty,
        reason: 'lib/ 引用了 const 表中不存在的 UnipageIcons 成员（拼写错误或旧名未映射）：$unknown',
      );

      final missing = _iconSet.keys.where((n) => !referenced.contains(n)).toList()..sort();
      final referencedIconCount = referenced.where((n) => _iconSet.containsKey(n)).length;
      final missingLines = missing.map((n) {
        final hex = _iconSet[n]!.toRadixString(16).toUpperCase().padLeft(4, '0');
        return '  $n (U+$hex)';
      }).join('\n');
      expect(
        missing.length,
        0,
        reason: '有 ${missing.length} 枚图标尚未被 lib/ 直接引用（release 树摇依赖页面真实引用；'
            '请用 UnipageIcons.<name> 落位，勿用动态 map / 运行时 IconData；当前已引用 $referencedIconCount 枚）：\n'
            '$missingLines',
      );
    });
  });
}
