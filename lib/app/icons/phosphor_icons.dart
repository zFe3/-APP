// GENERATED FILE — DO NOT EDIT BY HAND.
//
// Phosphor icons for 学生每日总览 (R23, P1: self-hosted TTF + const IconData tables).
// Regenerate with: python -X utf8 E:\dev\_tools\r23_w2\gen_phosphor_icons.py
//
// Source / provenance
//   Fonts:      Phosphor-Regular.ttf, Phosphor-Fill.ttf from phosphor_flutter 2.1.0
//               (pub.dev, 2024-05-10; MIT). Font author: Phosphor Icons.
//   Codepoints: E:\dev\_tools\r23_w1\phosphor\codepoints.json (package-internal
//               regular/fill maps). Do NOT use the skill's 9 stale values.
//   License:    assets/fonts/Phosphor-LICENSE.txt (MIT, full text).
//   Package:    no third-party icon package is imported; fontPackage is omitted
//               because both families are local assets, not package assets.
//
// Usage rules (release tree-shaking depends on them)
//   * Regular is the default (outline); Fill is ONLY for selected / active /
//     locked / completed / primary-action / status-accent icons (audit §10).
//   * Only reference these `static const` members directly, e.g.
//     `Icon(PhosphorRegular.house)` or `PhosphorFill.lock`. Never construct
//     `IconData(codePoint, ...)` at runtime and never build a runtime
//     name→code map: release builds collect const IconData references and
//     fail with "Avoid non-constant invocations of IconData" otherwise.
//   * `@staticIconProvider` (Flutter 3.50+) is a documented hint; classes
//     carrying it must declare only static const members (true here: the
//     `fontFamily` string and the IconData constants).
//   * `matchTextDirection: true` is set on every entry per the W3 brief. In RTL
//     Flutter's Icon mirrors the whole glyph (Transform scale -1), not only
//     arrows/carets; this app is Chinese/LTR, so there is no visual effect
//     today. Revisit the flag for non-directional icons if RTL is ever added.
//
// Naming
//   Upstream kebab-case → lowerCamelCase: `coat-hanger` → `coatHanger`,
//   `arrow-left` → `arrowLeft`, `plus-circle` → `plusCircle`,
//   `dots-six-vertical` → `dotsSixVertical`, `t-shirt` → `tShirt`.
//   Every camel name is unique and none collides with a Dart keyword
//   (verified by the generator + verify_icons.py). No aliases are needed.

import 'package:flutter/widgets.dart';

/// Phosphor Regular (outline) — the default weight for every icon.
///
/// 103 icons: every Phosphor name referenced by the R23 W1 audit
/// mapping (§7, 89 unique names) plus the scenario names in §8–§10 and
/// the names requested in the W3 brief (e.g. x-circle, power, archive,
/// calendar-blank, cloud-rain, cloud-snow, shirt-folded, square).
/// Codepoints come from the package-internal codepoints.json (NOT the
/// stale skill values); names are upstream kebab-case → lowerCamelCase.
@staticIconProvider
abstract final class PhosphorRegular {
  /// Font family registered in pubspec.yaml (`flutter.fonts`, weight 400).
  static const String fontFamily = 'PhosphorRegular';

  static const IconData alarm                 = IconData(0xE006, fontFamily: fontFamily, matchTextDirection: true); // alarm
  static const IconData archive               = IconData(0xE00C, fontFamily: fontFamily, matchTextDirection: true); // archive
  static const IconData arrowCounterClockwise = IconData(0xE038, fontFamily: fontFamily, matchTextDirection: true); // arrow-counter-clockwise
  static const IconData arrowLeft             = IconData(0xE058, fontFamily: fontFamily, matchTextDirection: true); // arrow-left
  static const IconData arrowRight            = IconData(0xE06C, fontFamily: fontFamily, matchTextDirection: true); // arrow-right
  static const IconData arrowsClockwise       = IconData(0xE094, fontFamily: fontFamily, matchTextDirection: true); // arrows-clockwise
  static const IconData arrowsLeftRight       = IconData(0xE0A0, fontFamily: fontFamily, matchTextDirection: true); // arrows-left-right
  static const IconData basket                = IconData(0xE964, fontFamily: fontFamily, matchTextDirection: true); // basket
  static const IconData batteryCharging       = IconData(0xE0BA, fontFamily: fontFamily, matchTextDirection: true); // battery-charging
  static const IconData bell                  = IconData(0xE0CE, fontFamily: fontFamily, matchTextDirection: true); // bell
  static const IconData bellRinging           = IconData(0xE5E8, fontFamily: fontFamily, matchTextDirection: true); // bell-ringing
  static const IconData bellSlash             = IconData(0xE0D4, fontFamily: fontFamily, matchTextDirection: true); // bell-slash
  static const IconData buildings             = IconData(0xE102, fontFamily: fontFamily, matchTextDirection: true); // buildings
  static const IconData calendar              = IconData(0xE108, fontFamily: fontFamily, matchTextDirection: true); // calendar
  static const IconData calendarBlank         = IconData(0xE10A, fontFamily: fontFamily, matchTextDirection: true); // calendar-blank
  static const IconData calendarCheck         = IconData(0xE712, fontFamily: fontFamily, matchTextDirection: true); // calendar-check
  static const IconData calendarDot           = IconData(0xE7B2, fontFamily: fontFamily, matchTextDirection: true); // calendar-dot
  static const IconData calendarDots          = IconData(0xE7B4, fontFamily: fontFamily, matchTextDirection: true); // calendar-dots
  static const IconData calendarPlus          = IconData(0xE714, fontFamily: fontFamily, matchTextDirection: true); // calendar-plus
  static const IconData calendarX             = IconData(0xE10C, fontFamily: fontFamily, matchTextDirection: true); // calendar-x
  static const IconData caretDown             = IconData(0xE136, fontFamily: fontFamily, matchTextDirection: true); // caret-down
  static const IconData caretLeft             = IconData(0xE138, fontFamily: fontFamily, matchTextDirection: true); // caret-left
  static const IconData caretRight            = IconData(0xE13A, fontFamily: fontFamily, matchTextDirection: true); // caret-right
  static const IconData caretUp               = IconData(0xE13C, fontFamily: fontFamily, matchTextDirection: true); // caret-up
  static const IconData check                 = IconData(0xE182, fontFamily: fontFamily, matchTextDirection: true); // check
  static const IconData checkCircle           = IconData(0xE184, fontFamily: fontFamily, matchTextDirection: true); // check-circle
  static const IconData checkSquare           = IconData(0xE186, fontFamily: fontFamily, matchTextDirection: true); // check-square
  static const IconData checks                = IconData(0xE53A, fontFamily: fontFamily, matchTextDirection: true); // checks
  static const IconData clock                 = IconData(0xE19A, fontFamily: fontFamily, matchTextDirection: true); // clock
  static const IconData cloud                 = IconData(0xE1AA, fontFamily: fontFamily, matchTextDirection: true); // cloud
  static const IconData cloudFog              = IconData(0xE53C, fontFamily: fontFamily, matchTextDirection: true); // cloud-fog
  static const IconData cloudLightning        = IconData(0xE1B2, fontFamily: fontFamily, matchTextDirection: true); // cloud-lightning
  static const IconData cloudRain             = IconData(0xE1B4, fontFamily: fontFamily, matchTextDirection: true); // cloud-rain
  static const IconData cloudSnow             = IconData(0xE1B8, fontFamily: fontFamily, matchTextDirection: true); // cloud-snow
  static const IconData cloudSun              = IconData(0xE540, fontFamily: fontFamily, matchTextDirection: true); // cloud-sun
  static const IconData cloudX                = IconData(0xEA96, fontFamily: fontFamily, matchTextDirection: true); // cloud-x
  static const IconData coatHanger            = IconData(0xE7FE, fontFamily: fontFamily, matchTextDirection: true); // coat-hanger
  static const IconData coffee                = IconData(0xE1C2, fontFamily: fontFamily, matchTextDirection: true); // coffee
  static const IconData crosshair             = IconData(0xE1D6, fontFamily: fontFamily, matchTextDirection: true); // crosshair
  static const IconData dotsSixVertical       = IconData(0xEAE2, fontFamily: fontFamily, matchTextDirection: true); // dots-six-vertical
  static const IconData dotsThree             = IconData(0xE1FE, fontFamily: fontFamily, matchTextDirection: true); // dots-three
  static const IconData drop                  = IconData(0xE210, fontFamily: fontFamily, matchTextDirection: true); // drop
  static const IconData fileArrowUp           = IconData(0xE61E, fontFamily: fontFamily, matchTextDirection: true); // file-arrow-up
  static const IconData fire                  = IconData(0xE242, fontFamily: fontFamily, matchTextDirection: true); // fire
  static const IconData gear                  = IconData(0xE270, fontFamily: fontFamily, matchTextDirection: true); // gear
  static const IconData graduationCap         = IconData(0xE62C, fontFamily: fontFamily, matchTextDirection: true); // graduation-cap
  static const IconData handTap               = IconData(0xEC90, fontFamily: fontFamily, matchTextDirection: true); // hand-tap
  static const IconData hoodie                = IconData(0xECD0, fontFamily: fontFamily, matchTextDirection: true); // hoodie
  static const IconData hourglassLow          = IconData(0xE2B6, fontFamily: fontFamily, matchTextDirection: true); // hourglass-low
  static const IconData house                 = IconData(0xE2C2, fontFamily: fontFamily, matchTextDirection: true); // house
  static const IconData images                = IconData(0xE836, fontFamily: fontFamily, matchTextDirection: true); // images
  static const IconData info                  = IconData(0xE2CE, fontFamily: fontFamily, matchTextDirection: true); // info
  static const IconData key                   = IconData(0xE2D6, fontFamily: fontFamily, matchTextDirection: true); // key
  static const IconData lightbulb             = IconData(0xE2DC, fontFamily: fontFamily, matchTextDirection: true); // lightbulb
  static const IconData listBullets           = IconData(0xE2F2, fontFamily: fontFamily, matchTextDirection: true); // list-bullets
  static const IconData listChecks            = IconData(0xEADC, fontFamily: fontFamily, matchTextDirection: true); // list-checks
  static const IconData listDashes            = IconData(0xE2F4, fontFamily: fontFamily, matchTextDirection: true); // list-dashes
  static const IconData listPlus              = IconData(0xE2F8, fontFamily: fontFamily, matchTextDirection: true); // list-plus
  static const IconData lock                  = IconData(0xE2FA, fontFamily: fontFamily, matchTextDirection: true); // lock
  static const IconData lockOpen              = IconData(0xE306, fontFamily: fontFamily, matchTextDirection: true); // lock-open
  static const IconData lockSimple            = IconData(0xE308, fontFamily: fontFamily, matchTextDirection: true); // lock-simple
  static const IconData magnifyingGlass       = IconData(0xE30C, fontFamily: fontFamily, matchTextDirection: true); // magnifying-glass
  static const IconData mapPin                = IconData(0xE316, fontFamily: fontFamily, matchTextDirection: true); // map-pin
  static const IconData minusCircle           = IconData(0xE32C, fontFamily: fontFamily, matchTextDirection: true); // minus-circle
  static const IconData package               = IconData(0xE390, fontFamily: fontFamily, matchTextDirection: true); // package
  static const IconData pants                 = IconData(0xEC88, fontFamily: fontFamily, matchTextDirection: true); // pants
  static const IconData pause                 = IconData(0xE39E, fontFamily: fontFamily, matchTextDirection: true); // pause
  static const IconData pauseCircle           = IconData(0xE3A0, fontFamily: fontFamily, matchTextDirection: true); // pause-circle
  static const IconData pencilSimple          = IconData(0xE3B4, fontFamily: fontFamily, matchTextDirection: true); // pencil-simple
  static const IconData personSimpleRun       = IconData(0xE730, fontFamily: fontFamily, matchTextDirection: true); // person-simple-run
  static const IconData play                  = IconData(0xE3D0, fontFamily: fontFamily, matchTextDirection: true); // play
  static const IconData playCircle            = IconData(0xE3D2, fontFamily: fontFamily, matchTextDirection: true); // play-circle
  static const IconData plugsConnected        = IconData(0xEB5A, fontFamily: fontFamily, matchTextDirection: true); // plugs-connected
  static const IconData plus                  = IconData(0xE3D4, fontFamily: fontFamily, matchTextDirection: true); // plus
  static const IconData plusCircle            = IconData(0xE3D6, fontFamily: fontFamily, matchTextDirection: true); // plus-circle
  static const IconData power                 = IconData(0xE3DA, fontFamily: fontFamily, matchTextDirection: true); // power
  static const IconData question              = IconData(0xE3E8, fontFamily: fontFamily, matchTextDirection: true); // question
  static const IconData sealCheck             = IconData(0xE606, fontFamily: fontFamily, matchTextDirection: true); // seal-check
  static const IconData shirtFolded           = IconData(0xEA92, fontFamily: fontFamily, matchTextDirection: true); // shirt-folded
  static const IconData signOut               = IconData(0xE42A, fontFamily: fontFamily, matchTextDirection: true); // sign-out
  static const IconData skipForward           = IconData(0xE5A6, fontFamily: fontFamily, matchTextDirection: true); // skip-forward
  static const IconData slidersHorizontal     = IconData(0xE434, fontFamily: fontFamily, matchTextDirection: true); // sliders-horizontal
  static const IconData sneaker               = IconData(0xE80C, fontFamily: fontFamily, matchTextDirection: true); // sneaker
  static const IconData snowflake             = IconData(0xE5AA, fontFamily: fontFamily, matchTextDirection: true); // snowflake
  static const IconData sparkle               = IconData(0xE6A2, fontFamily: fontFamily, matchTextDirection: true); // sparkle
  static const IconData speakerSlash          = IconData(0xE45A, fontFamily: fontFamily, matchTextDirection: true); // speaker-slash
  static const IconData square                = IconData(0xE45E, fontFamily: fontFamily, matchTextDirection: true); // square
  static const IconData sun                   = IconData(0xE472, fontFamily: fontFamily, matchTextDirection: true); // sun
  static const IconData tShirt                = IconData(0xE670, fontFamily: fontFamily, matchTextDirection: true); // t-shirt
  static const IconData target                = IconData(0xE47C, fontFamily: fontFamily, matchTextDirection: true); // target
  static const IconData thermometer           = IconData(0xE5C6, fontFamily: fontFamily, matchTextDirection: true); // thermometer
  static const IconData thermometerCold       = IconData(0xE5C8, fontFamily: fontFamily, matchTextDirection: true); // thermometer-cold
  static const IconData timer                 = IconData(0xE492, fontFamily: fontFamily, matchTextDirection: true); // timer
  static const IconData trash                 = IconData(0xE4A6, fontFamily: fontFamily, matchTextDirection: true); // trash
  static const IconData tray                  = IconData(0xE4AA, fontFamily: fontFamily, matchTextDirection: true); // tray
  static const IconData uploadSimple          = IconData(0xE4C0, fontFamily: fontFamily, matchTextDirection: true); // upload-simple
  static const IconData warning               = IconData(0xE4E0, fontFamily: fontFamily, matchTextDirection: true); // warning
  static const IconData warningCircle         = IconData(0xE4E2, fontFamily: fontFamily, matchTextDirection: true); // warning-circle
  static const IconData washingMachine        = IconData(0xEDE8, fontFamily: fontFamily, matchTextDirection: true); // washing-machine
  static const IconData watch                 = IconData(0xE4E6, fontFamily: fontFamily, matchTextDirection: true); // watch
  static const IconData wind                  = IconData(0xE5D2, fontFamily: fontFamily, matchTextDirection: true); // wind
  static const IconData x                     = IconData(0xE4F6, fontFamily: fontFamily, matchTextDirection: true); // x
  static const IconData xCircle               = IconData(0xE4F8, fontFamily: fontFamily, matchTextDirection: true); // x-circle
}

/// Phosphor Fill — solid weight, ONLY for selected / active / locked /
/// completed / primary-action / status-accent icons (audit §10).
/// Do not use it for ordinary navigation, list rows or body icons.
///
/// 103 icons: every Phosphor name referenced by the R23 W1 audit
/// mapping (§7, 89 unique names) plus the scenario names in §8–§10 and
/// the names requested in the W3 brief (e.g. x-circle, power, archive,
/// calendar-blank, cloud-rain, cloud-snow, shirt-folded, square).
/// Codepoints come from the package-internal codepoints.json (NOT the
/// stale skill values); names are upstream kebab-case → lowerCamelCase.
@staticIconProvider
abstract final class PhosphorFill {
  /// Font family registered in pubspec.yaml (`flutter.fonts`, weight 400).
  static const String fontFamily = 'PhosphorFill';

  static const IconData alarm                 = IconData(0xE006, fontFamily: fontFamily, matchTextDirection: true); // alarm
  static const IconData archive               = IconData(0xE00C, fontFamily: fontFamily, matchTextDirection: true); // archive
  static const IconData arrowCounterClockwise = IconData(0xE038, fontFamily: fontFamily, matchTextDirection: true); // arrow-counter-clockwise
  static const IconData arrowLeft             = IconData(0xE058, fontFamily: fontFamily, matchTextDirection: true); // arrow-left
  static const IconData arrowRight            = IconData(0xE06C, fontFamily: fontFamily, matchTextDirection: true); // arrow-right
  static const IconData arrowsClockwise       = IconData(0xE094, fontFamily: fontFamily, matchTextDirection: true); // arrows-clockwise
  static const IconData arrowsLeftRight       = IconData(0xE0A0, fontFamily: fontFamily, matchTextDirection: true); // arrows-left-right
  static const IconData basket                = IconData(0xE964, fontFamily: fontFamily, matchTextDirection: true); // basket
  static const IconData batteryCharging       = IconData(0xE0BA, fontFamily: fontFamily, matchTextDirection: true); // battery-charging
  static const IconData bell                  = IconData(0xE0CE, fontFamily: fontFamily, matchTextDirection: true); // bell
  static const IconData bellRinging           = IconData(0xE5E8, fontFamily: fontFamily, matchTextDirection: true); // bell-ringing
  static const IconData bellSlash             = IconData(0xE0D4, fontFamily: fontFamily, matchTextDirection: true); // bell-slash
  static const IconData buildings             = IconData(0xE102, fontFamily: fontFamily, matchTextDirection: true); // buildings
  static const IconData calendar              = IconData(0xE108, fontFamily: fontFamily, matchTextDirection: true); // calendar
  static const IconData calendarBlank         = IconData(0xE10A, fontFamily: fontFamily, matchTextDirection: true); // calendar-blank
  static const IconData calendarCheck         = IconData(0xE712, fontFamily: fontFamily, matchTextDirection: true); // calendar-check
  static const IconData calendarDot           = IconData(0xE7B2, fontFamily: fontFamily, matchTextDirection: true); // calendar-dot
  static const IconData calendarDots          = IconData(0xE7B4, fontFamily: fontFamily, matchTextDirection: true); // calendar-dots
  static const IconData calendarPlus          = IconData(0xE714, fontFamily: fontFamily, matchTextDirection: true); // calendar-plus
  static const IconData calendarX             = IconData(0xE10C, fontFamily: fontFamily, matchTextDirection: true); // calendar-x
  static const IconData caretDown             = IconData(0xE136, fontFamily: fontFamily, matchTextDirection: true); // caret-down
  static const IconData caretLeft             = IconData(0xE138, fontFamily: fontFamily, matchTextDirection: true); // caret-left
  static const IconData caretRight            = IconData(0xE13A, fontFamily: fontFamily, matchTextDirection: true); // caret-right
  static const IconData caretUp               = IconData(0xE13C, fontFamily: fontFamily, matchTextDirection: true); // caret-up
  static const IconData check                 = IconData(0xE182, fontFamily: fontFamily, matchTextDirection: true); // check
  static const IconData checkCircle           = IconData(0xE184, fontFamily: fontFamily, matchTextDirection: true); // check-circle
  static const IconData checkSquare           = IconData(0xE186, fontFamily: fontFamily, matchTextDirection: true); // check-square
  static const IconData checks                = IconData(0xE53A, fontFamily: fontFamily, matchTextDirection: true); // checks
  static const IconData clock                 = IconData(0xE19A, fontFamily: fontFamily, matchTextDirection: true); // clock
  static const IconData cloud                 = IconData(0xE1AA, fontFamily: fontFamily, matchTextDirection: true); // cloud
  static const IconData cloudFog              = IconData(0xE53C, fontFamily: fontFamily, matchTextDirection: true); // cloud-fog
  static const IconData cloudLightning        = IconData(0xE1B2, fontFamily: fontFamily, matchTextDirection: true); // cloud-lightning
  static const IconData cloudRain             = IconData(0xE1B4, fontFamily: fontFamily, matchTextDirection: true); // cloud-rain
  static const IconData cloudSnow             = IconData(0xE1B8, fontFamily: fontFamily, matchTextDirection: true); // cloud-snow
  static const IconData cloudSun              = IconData(0xE540, fontFamily: fontFamily, matchTextDirection: true); // cloud-sun
  static const IconData cloudX                = IconData(0xEA96, fontFamily: fontFamily, matchTextDirection: true); // cloud-x
  static const IconData coatHanger            = IconData(0xE7FE, fontFamily: fontFamily, matchTextDirection: true); // coat-hanger
  static const IconData coffee                = IconData(0xE1C2, fontFamily: fontFamily, matchTextDirection: true); // coffee
  static const IconData crosshair             = IconData(0xE1D6, fontFamily: fontFamily, matchTextDirection: true); // crosshair
  static const IconData dotsSixVertical       = IconData(0xEAE2, fontFamily: fontFamily, matchTextDirection: true); // dots-six-vertical
  static const IconData dotsThree             = IconData(0xE1FE, fontFamily: fontFamily, matchTextDirection: true); // dots-three
  static const IconData drop                  = IconData(0xE210, fontFamily: fontFamily, matchTextDirection: true); // drop
  static const IconData fileArrowUp           = IconData(0xE61E, fontFamily: fontFamily, matchTextDirection: true); // file-arrow-up
  static const IconData fire                  = IconData(0xE242, fontFamily: fontFamily, matchTextDirection: true); // fire
  static const IconData gear                  = IconData(0xE270, fontFamily: fontFamily, matchTextDirection: true); // gear
  static const IconData graduationCap         = IconData(0xE62C, fontFamily: fontFamily, matchTextDirection: true); // graduation-cap
  static const IconData handTap               = IconData(0xEC90, fontFamily: fontFamily, matchTextDirection: true); // hand-tap
  static const IconData hoodie                = IconData(0xECD0, fontFamily: fontFamily, matchTextDirection: true); // hoodie
  static const IconData hourglassLow          = IconData(0xE2B6, fontFamily: fontFamily, matchTextDirection: true); // hourglass-low
  static const IconData house                 = IconData(0xE2C2, fontFamily: fontFamily, matchTextDirection: true); // house
  static const IconData images                = IconData(0xE836, fontFamily: fontFamily, matchTextDirection: true); // images
  static const IconData info                  = IconData(0xE2CE, fontFamily: fontFamily, matchTextDirection: true); // info
  static const IconData key                   = IconData(0xE2D6, fontFamily: fontFamily, matchTextDirection: true); // key
  static const IconData lightbulb             = IconData(0xE2DC, fontFamily: fontFamily, matchTextDirection: true); // lightbulb
  static const IconData listBullets           = IconData(0xE2F2, fontFamily: fontFamily, matchTextDirection: true); // list-bullets
  static const IconData listChecks            = IconData(0xEADC, fontFamily: fontFamily, matchTextDirection: true); // list-checks
  static const IconData listDashes            = IconData(0xE2F4, fontFamily: fontFamily, matchTextDirection: true); // list-dashes
  static const IconData listPlus              = IconData(0xE2F8, fontFamily: fontFamily, matchTextDirection: true); // list-plus
  static const IconData lock                  = IconData(0xE2FA, fontFamily: fontFamily, matchTextDirection: true); // lock
  static const IconData lockOpen              = IconData(0xE306, fontFamily: fontFamily, matchTextDirection: true); // lock-open
  static const IconData lockSimple            = IconData(0xE308, fontFamily: fontFamily, matchTextDirection: true); // lock-simple
  static const IconData magnifyingGlass       = IconData(0xE30C, fontFamily: fontFamily, matchTextDirection: true); // magnifying-glass
  static const IconData mapPin                = IconData(0xE316, fontFamily: fontFamily, matchTextDirection: true); // map-pin
  static const IconData minusCircle           = IconData(0xE32C, fontFamily: fontFamily, matchTextDirection: true); // minus-circle
  static const IconData package               = IconData(0xE390, fontFamily: fontFamily, matchTextDirection: true); // package
  static const IconData pants                 = IconData(0xEC88, fontFamily: fontFamily, matchTextDirection: true); // pants
  static const IconData pause                 = IconData(0xE39E, fontFamily: fontFamily, matchTextDirection: true); // pause
  static const IconData pauseCircle           = IconData(0xE3A0, fontFamily: fontFamily, matchTextDirection: true); // pause-circle
  static const IconData pencilSimple          = IconData(0xE3B4, fontFamily: fontFamily, matchTextDirection: true); // pencil-simple
  static const IconData personSimpleRun       = IconData(0xE730, fontFamily: fontFamily, matchTextDirection: true); // person-simple-run
  static const IconData play                  = IconData(0xE3D0, fontFamily: fontFamily, matchTextDirection: true); // play
  static const IconData playCircle            = IconData(0xE3D2, fontFamily: fontFamily, matchTextDirection: true); // play-circle
  static const IconData plugsConnected        = IconData(0xEB5A, fontFamily: fontFamily, matchTextDirection: true); // plugs-connected
  static const IconData plus                  = IconData(0xE3D4, fontFamily: fontFamily, matchTextDirection: true); // plus
  static const IconData plusCircle            = IconData(0xE3D6, fontFamily: fontFamily, matchTextDirection: true); // plus-circle
  static const IconData power                 = IconData(0xE3DA, fontFamily: fontFamily, matchTextDirection: true); // power
  static const IconData question              = IconData(0xE3E8, fontFamily: fontFamily, matchTextDirection: true); // question
  static const IconData sealCheck             = IconData(0xE606, fontFamily: fontFamily, matchTextDirection: true); // seal-check
  static const IconData shirtFolded           = IconData(0xEA92, fontFamily: fontFamily, matchTextDirection: true); // shirt-folded
  static const IconData signOut               = IconData(0xE42A, fontFamily: fontFamily, matchTextDirection: true); // sign-out
  static const IconData skipForward           = IconData(0xE5A6, fontFamily: fontFamily, matchTextDirection: true); // skip-forward
  static const IconData slidersHorizontal     = IconData(0xE434, fontFamily: fontFamily, matchTextDirection: true); // sliders-horizontal
  static const IconData sneaker               = IconData(0xE80C, fontFamily: fontFamily, matchTextDirection: true); // sneaker
  static const IconData snowflake             = IconData(0xE5AA, fontFamily: fontFamily, matchTextDirection: true); // snowflake
  static const IconData sparkle               = IconData(0xE6A2, fontFamily: fontFamily, matchTextDirection: true); // sparkle
  static const IconData speakerSlash          = IconData(0xE45A, fontFamily: fontFamily, matchTextDirection: true); // speaker-slash
  static const IconData square                = IconData(0xE45E, fontFamily: fontFamily, matchTextDirection: true); // square
  static const IconData sun                   = IconData(0xE472, fontFamily: fontFamily, matchTextDirection: true); // sun
  static const IconData tShirt                = IconData(0xE670, fontFamily: fontFamily, matchTextDirection: true); // t-shirt
  static const IconData target                = IconData(0xE47C, fontFamily: fontFamily, matchTextDirection: true); // target
  static const IconData thermometer           = IconData(0xE5C6, fontFamily: fontFamily, matchTextDirection: true); // thermometer
  static const IconData thermometerCold       = IconData(0xE5C8, fontFamily: fontFamily, matchTextDirection: true); // thermometer-cold
  static const IconData timer                 = IconData(0xE492, fontFamily: fontFamily, matchTextDirection: true); // timer
  static const IconData trash                 = IconData(0xE4A6, fontFamily: fontFamily, matchTextDirection: true); // trash
  static const IconData tray                  = IconData(0xE4AA, fontFamily: fontFamily, matchTextDirection: true); // tray
  static const IconData uploadSimple          = IconData(0xE4C0, fontFamily: fontFamily, matchTextDirection: true); // upload-simple
  static const IconData warning               = IconData(0xE4E0, fontFamily: fontFamily, matchTextDirection: true); // warning
  static const IconData warningCircle         = IconData(0xE4E2, fontFamily: fontFamily, matchTextDirection: true); // warning-circle
  static const IconData washingMachine        = IconData(0xEDE8, fontFamily: fontFamily, matchTextDirection: true); // washing-machine
  static const IconData watch                 = IconData(0xE4E6, fontFamily: fontFamily, matchTextDirection: true); // watch
  static const IconData wind                  = IconData(0xE5D2, fontFamily: fontFamily, matchTextDirection: true); // wind
  static const IconData x                     = IconData(0xE4F6, fontFamily: fontFamily, matchTextDirection: true); // x
  static const IconData xCircle               = IconData(0xE4F8, fontFamily: fontFamily, matchTextDirection: true); // x-circle
}
