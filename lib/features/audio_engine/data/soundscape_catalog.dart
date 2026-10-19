/// 音景演化阶级
enum SoundscapeStage {
  stage1('初见', 0, '基底自然环境层'),
  stage2('萌芽', 1, '融入半倍频律动脉冲'),
  stage3('共生', 3, '浮现温暖和弦铺底'),
  stage4('完满', 6, '解锁空灵泛音风铃与自定义混音');

  final String title;
  final int requiredSessions;
  final String description;

  const SoundscapeStage(this.title, this.requiredSessions, this.description);
}

/// 音景单轨定义
class SoundscapeStemDefinition {
  final String id;
  final String name;
  final String assetPath;
  final double defaultGain;
  final bool isLooping;

  const SoundscapeStemDefinition({
    required this.id,
    required this.name,
    required this.assetPath,
    this.defaultGain = 0.7,
    this.isLooping = true,
  });
}

/// 音景主题元数据与 4 轨素材配置
class SoundscapeTheme {
  final String id;
  final String title;
  final String englishTitle;
  final String emoji;
  final String description;
  final double baseBpm; // 半倍频基准 BPM，默认 72.5
  final bool isPremium;
  final SoundscapeStemDefinition ambienceStem;
  final SoundscapeStemDefinition padStem;
  final SoundscapeStemDefinition pulseStem;
  final SoundscapeStemDefinition sparklesStem;

  const SoundscapeTheme({
    required this.id,
    required this.title,
    required this.englishTitle,
    required this.emoji,
    required this.description,
    this.baseBpm = 72.5,
    this.isPremium = false,
    required this.ambienceStem,
    required this.padStem,
    required this.pulseStem,
    required this.sparklesStem,
  });

  /// 暮色森林 (Moss & Mist) - 永久免费首发主题
  static const SoundscapeTheme mossMist = SoundscapeTheme(
    id: 'moss_mist',
    title: '暮色森林',
    englishTitle: 'Moss & Mist',
    emoji: '🌲',
    description: '松林微风与清澈溪流，伴随木质马林巴律动与温暖大提琴铺底。',
    baseBpm: 72.5,
    isPremium: false,
    ambienceStem: SoundscapeStemDefinition(
      id: 'moss_ambience',
      name: '松林微风与落叶',
      assetPath: 'assets/audio/moss_mist/ambience.ogg',
      defaultGain: 0.72,
    ),
    padStem: SoundscapeStemDefinition(
      id: 'moss_pad',
      name: '大提琴温暖铺底',
      assetPath: 'assets/audio/moss_mist/pad.ogg',
      defaultGain: 0.65,
    ),
    pulseStem: SoundscapeStemDefinition(
      id: 'moss_pulse',
      name: '木质马林巴半倍频律动',
      assetPath: 'assets/audio/moss_mist/pulse.ogg',
      defaultGain: 0.72,
    ),
    sparklesStem: SoundscapeStemDefinition(
      id: 'moss_sparkles',
      name: '空灵山谷风铃与泛音',
      assetPath: 'assets/audio/moss_mist/sparkles.ogg',
      defaultGain: 0.85,
      isLooping: false,
    ),
  );

  /// 日落沙丘 (Golden Dune)
  static const SoundscapeTheme goldenDune = SoundscapeTheme(
    id: 'golden_dune',
    title: '日落沙丘',
    englishTitle: 'Golden Dune',
    emoji: '🌅',
    description: '旷野暖风与细沙流动，融入磁带质感暖色合成器与柔和手碟脉冲。',
    baseBpm: 72.5,
    isPremium: true,
    ambienceStem: SoundscapeStemDefinition(
      id: 'dune_ambience',
      name: '旷野暖风与细沙',
      assetPath: 'assets/audio/golden_dune/ambience.ogg',
      defaultGain: 0.70,
    ),
    padStem: SoundscapeStemDefinition(
      id: 'dune_pad',
      name: '磁带复古合成器',
      assetPath: 'assets/audio/golden_dune/pad.ogg',
      defaultGain: 0.62,
    ),
    pulseStem: SoundscapeStemDefinition(
      id: 'dune_pulse',
      name: '手碟 (Hang Drum) 脉冲',
      assetPath: 'assets/audio/golden_dune/pulse.ogg',
      defaultGain: 0.70,
    ),
    sparklesStem: SoundscapeStemDefinition(
      id: 'dune_sparkles',
      name: '暮色星群竖琴泛音',
      assetPath: 'assets/audio/golden_dune/sparkles.ogg',
      defaultGain: 0.80,
      isLooping: false,
    ),
  );

  /// 静谧深海 (Abyssal Calm)
  static const SoundscapeTheme abyssalCalm = SoundscapeTheme(
    id: 'abyssal_calm',
    title: '静谧深海',
    englishTitle: 'Abyssal Calm',
    emoji: '🌊',
    description: '远洋潮汐呼吸与水下包裹感，叠加水晶颂钵与发光水母清脆泛音。',
    baseBpm: 72.5,
    isPremium: true,
    ambienceStem: SoundscapeStemDefinition(
      id: 'sea_ambience',
      name: '远洋潮汐与深水包裹',
      assetPath: 'assets/audio/abyssal_calm/ambience.ogg',
      defaultGain: 0.75,
    ),
    padStem: SoundscapeStemDefinition(
      id: 'sea_pad',
      name: '水晶颂钵绵长共鸣',
      assetPath: 'assets/audio/abyssal_calm/pad.ogg',
      defaultGain: 0.68,
    ),
    pulseStem: SoundscapeStemDefinition(
      id: 'sea_pulse',
      name: '温柔声呐低频脉冲',
      assetPath: 'assets/audio/abyssal_calm/pulse.ogg',
      defaultGain: 0.68,
    ),
    sparklesStem: SoundscapeStemDefinition(
      id: 'sea_sparkles',
      name: '水母泛音泡泡与鲸鸣',
      assetPath: 'assets/audio/abyssal_calm/sparkles.ogg',
      defaultGain: 0.85,
      isLooping: false,
    ),
  );

  static const List<SoundscapeTheme> allThemes = [
    mossMist,
    goldenDune,
    abyssalCalm,
  ];

  static SoundscapeTheme findById(String id) {
    return allThemes.firstWhere(
      (theme) => theme.id == id,
      orElse: () => mossMist,
    );
  }
}
