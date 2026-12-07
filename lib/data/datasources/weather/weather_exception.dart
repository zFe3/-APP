/// 天气取数失败的类型化错误。UI 只认这个，不接触 HTTP 细节。
class WeatherException implements Exception {
  const WeatherException(this.message, {this.statusCode, this.retryable = false});

  final String message;
  final int? statusCode;
  final bool retryable;

  /// 给用户看的文案（不暴露堆栈或内部字段）
  String get userMessage => switch (statusCode) {
        401 || 403 => '天气服务凭据无效，请在设置里重新填写 API Key',
        404 => '天气服务地址配置有误，请检查 API Host',
        429 => '今日天气查询次数已用完，明天恢复',
        _ => retryable ? '网络不稳定，稍后重试' : '天气数据获取失败',
      };

  @override
  String toString() =>
      'WeatherException($message${statusCode != null ? ", status=$statusCode" : ""})';
}

class WeatherParseException extends WeatherException {
  const WeatherParseException(super.message);
}
