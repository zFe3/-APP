/// 内置城市。
///
/// 为什么不让用户自由搜索城市？因为**按名字搜城市需要地理编码**：
/// 和风的 GeoAPI 要 Key，而"不填 Key 也能用"是产品承诺。
/// 所以首版给固定列表（覆盖主要校区/城市），下一步再支持
/// "有 Key 时按名字搜索、无 Key 时只能从列表选"。
class CityPreset {
  const CityPreset({
    required this.name,
    required this.admArea,
    required this.latitude,
    required this.longitude,
  });

  final String name;
  final String admArea;
  final double latitude;
  final double longitude;
}

const kCityPresets = <CityPreset>[
  CityPreset(
      name: '大连·凌水',
      admArea: '辽宁',
      latitude: 38.95,
      longitude: 121.58),
  CityPreset(name: '大连·市区', admArea: '辽宁', latitude: 38.91, longitude: 121.61),
  CityPreset(name: '北京', admArea: '北京', latitude: 39.90, longitude: 116.41),
  CityPreset(name: '上海', admArea: '上海', latitude: 31.23, longitude: 121.47),
  CityPreset(name: '广州', admArea: '广东', latitude: 23.13, longitude: 113.26),
  CityPreset(name: '成都', admArea: '四川', latitude: 30.66, longitude: 104.07),
  CityPreset(name: '哈尔滨', admArea: '黑龙江', latitude: 45.80, longitude: 126.53),
  CityPreset(name: '西安', admArea: '陕西', latitude: 34.34, longitude: 108.94),
];
