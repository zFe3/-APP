// ignore_for_file: avoid_print
import "package:student_overview/core/constants/enums.dart";
import "package:student_overview/domain/demo_wardrobe.dart";
import "package:student_overview/domain/models.dart";
import "package:student_overview/domain/outfit_engine.dart";
import "package:student_overview/domain/thermal_model.dart";

void main() {
  const e = OutfitEngine(ThermalParams());
  for (final t in [15.0, 14.0, 16.0]) {
    final r = e.debugRanking(
      wardrobe: demoWardrobe,
      weather: WeatherInput(
          feelsC: t, windScale: 3, activity: Activity.pe, peVenue: PeVenue.outdoor),
    );
    print("── PE $t C ──");
    for (final x in r) {
      print("  ${x.penalty.toStringAsFixed(4)}  ${x.signature}  cov=${x.coverage.toStringAsFixed(2)}");
    }
  }
}
