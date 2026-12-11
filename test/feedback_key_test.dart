import 'package:flutter_test/flutter_test.dart';
import 'package:student_overview/app/providers.dart';
import 'package:student_overview/domain/demo_wardrobe.dart';
import 'package:student_overview/domain/outfit_service.dart';
import 'package:student_overview/domain/weather_digest.dart';

void main() {
  const service = OutfitService();

  OutfitRecommendation at(double feels) => service.recommend(
        digest: WeatherDigest(feels: feels, windScale: 2, precipProb: 20),
        wardrobe: demoWardrobe,
        shoes: demoShoes,
      )!;

  test('评价对象跟着「这一套 + 这个温度」走', () {
    final warm = at(10);
    final colder = at(-5);

    // 同一套衣服、同一温度：同一个评价对象（刷新天气不该清掉刚写的评价）
    expect(outfitVoteKey(at(10)), outfitVoteKey(warm));

    // 换了衣服：不同对象 —— 这就是「换一套之后可以重新评价」
    expect(outfitVoteKey(warm), isNot(outfitVoteKey(colder)));

    // 同一套衣服但城市温度不同：也是不同对象，否则换城市会带着上一条评价
    final sameOutfitOtherTemp = outfitVoteKey(
      service.recommend(
        digest: WeatherDigest(
          feels: warm.digest.feels + 8,
          windScale: 2,
          precipProb: 20,
        ),
        wardrobe: demoWardrobe,
        shoes: demoShoes,
      )!,
    );
    expect(sameOutfitOtherTemp, isNot(outfitVoteKey(warm)));
  });

  test('温度只按 0.5℃ 抖动时不换评价对象', () {
    final a = outfitVoteKey(at(10.0));
    final b = outfitVoteKey(at(10.2));
    expect(a, b);
  });
}
