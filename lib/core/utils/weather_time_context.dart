import '../theme/palette_tokens.dart';

class WeatherTimeContext {
  /// 根据当前色板与时间生成富有文学呼吸感的问候语
  static String getGreeting(PaletteToken palette) {
    switch (palette.id) {
      case 'dawn':
        return '“晨雾微凉，露水未干，\n出门迈开柔和步伐，唤醒身体。”';
      case 'day':
        return '“日光温和，清风徐徐，\n放下案头杂绪，出门走走透透气。”';
      case 'sunset':
        return '“今晚 18:45 有晚霞，\n出门把脑子吹空 15 分钟吧。”';
      case 'night':
        return '“夜幕低垂，万籁俱寂，\n让每一次呼吸带走一整天的疲惫。”';
      case 'rain':
        return '“窗外细雨绵绵，雨幕微凉，\n在雨声节奏中寻找内心的宁静。”';
      default:
        return '“深吸一口气，\n让步伐带走所有的执念与焦虑。”';
    }
  }

  /// 顶部环境栏状态文案 (时间 · 天气 · 耳机)
  static String getStatusLine(PaletteToken palette, {DateTime? now}) {
    final time = now ?? DateTime.now();
    final hourStr = (time.hour % 12 == 0 ? 12 : time.hour % 12).toString().padLeft(2, '0');
    final minuteStr = time.minute.toString().padLeft(2, '0');
    final ampm = time.hour >= 12 ? 'PM' : 'AM';

    String weatherDesc;
    switch (palette.id) {
      case 'dawn':
        weatherDesc = '晨雾 16°C';
        break;
      case 'day':
        weatherDesc = '晴朗 22°C';
        break;
      case 'sunset':
        weatherDesc = '微风 19°C';
        break;
      case 'night':
        weatherDesc = '清爽 15°C';
        break;
      case 'rain':
        weatherDesc = '微雨 17°C';
        break;
      default:
        weatherDesc = '微风 19°C';
    }

    return '$hourStr:$minuteStr $ampm · $weatherDesc';
  }
}
