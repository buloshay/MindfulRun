import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Phase 7: StoreKit 本地沙盒配置与内购阶梯校验', () {
    late File storekitFile;
    late Map<String, dynamic> storekitJson;

    setUp(() {
      storekitFile = File('ios/Runner/MindfulRun_Products.storekit');
      expect(storekitFile.existsSync(), isTrue,
          reason: 'MindfulRun_Products.storekit 必须存在于 ios/Runner/ 目录');
      final content = storekitFile.readAsStringSync();
      storekitJson = jsonDecode(content) as Map<String, dynamic>;
    });

    test('1. StoreKit 基础元信息与协议版本合法性', () {
      expect(storekitJson['identifier'], isNotEmpty);
      expect(storekitJson['version'], isNotNull);
      expect(storekitJson['version']['major'], greaterThanOrEqualTo(3));
    });

    test('2. 终身买断商品 (mindfulrun_plus_lifetime) 配置合规', () {
      final products = (storekitJson['products'] as List).cast<Map<String, dynamic>>();
      final lifetime = products.firstWhere(
        (p) => p['productID'] == 'mindfulrun_plus_lifetime',
        orElse: () => {},
      );
      expect(lifetime, isNotEmpty, reason: '必须包含 mindfulrun_plus_lifetime 非消耗型商品');
      expect(lifetime['type'], equals('NonConsumable'));
      expect(lifetime['displayPrice'], equals('59.99'));
      expect(lifetime['familyShareable'], isTrue);

      final localizations = (lifetime['localizations'] as List).cast<Map<String, dynamic>>();
      final zh = localizations.firstWhere((l) => l['locale'] == 'zh_CN');
      final en = localizations.firstWhere((l) => l['locale'] == 'en_US');
      expect(zh['displayName'], equals('终身栖息地'));
      expect(en['displayName'], equals('Lifetime Sanctuary'));
    });

    test('3. 自动续期订阅组包含月度与年度(带7天免费试用)', () {
      final groups = (storekitJson['subscriptionGroups'] as List).cast<Map<String, dynamic>>();
      expect(groups, isNotEmpty, reason: '必须包含订阅组');

      final group = groups.first;
      final subscriptions = (group['subscriptions'] as List).cast<Map<String, dynamic>>();

      // 月度订阅
      final monthly = subscriptions.firstWhere(
        (s) => s['productID'] == 'mindfulrun_plus_monthly',
        orElse: () => {},
      );
      expect(monthly, isNotEmpty);
      expect(monthly['type'], equals('RecurringSubscription'));
      expect(monthly['recurringSubscriptionPeriod'], equals('P1M'));
      expect(monthly['displayPrice'], equals('3.99'));
      expect(monthly['familyShareable'], isTrue);

      // 年度订阅 (含 7 天免费试用)
      final annual = subscriptions.firstWhere(
        (s) => s['productID'] == 'mindfulrun_plus_annual',
        orElse: () => {},
      );
      expect(annual, isNotEmpty);
      expect(annual['type'], equals('RecurringSubscription'));
      expect(annual['recurringSubscriptionPeriod'], equals('P1Y'));
      expect(annual['displayPrice'], equals('24.99'));
      expect(annual['familyShareable'], isTrue);

      final introOffer = annual['introductoryOffer'] as Map<String, dynamic>?;
      expect(introOffer, isNotNull, reason: '年度订阅必须包含 7 天免费试用 introductoryOffer');
      expect(introOffer!['paymentMode'], equals('free'));
      expect(introOffer['subscriptionPeriod'], equals('P1W'));
      expect(introOffer['numberOfPeriods'], equals(1));
    });
  });

  group('Phase 7: iOS & Android 原生权限与配置合规化校验', () {
    test('1. iOS Info.plist 具备温暖克制的权限文案与后台音频模式', () {
      final infoPlistFile = File('ios/Runner/Info.plist');
      expect(infoPlistFile.existsSync(), isTrue);
      final content = infoPlistFile.readAsStringSync();

      // CFBundleDisplayName 规范
      expect(content, contains('<key>CFBundleDisplayName</key>'));
      expect(content, contains('<string>MindfulRun</string>'));

      // 运动与步频权限
      expect(content, contains('<key>NSMotionUsageDescription</key>'));
      expect(content, contains('步频（SPM）'));

      // 健康正念与步数权限
      expect(content, contains('<key>NSHealthShareUsageDescription</key>'));
      expect(content, contains('<key>NSHealthUpdateUsageDescription</key>'));
      expect(content, contains('正念分钟数'));

      // 后台音频
      expect(content, contains('<key>UIBackgroundModes</key>'));
      expect(content, contains('<string>audio</string>'));

      // 出口合规无豁免加密
      expect(content, contains('<key>ITSAppUsesNonExemptEncryption</key>'));
      expect(content, contains('<false/>'));
    });

    test('2. Android AndroidManifest.xml 包含运动、前台音频服务及保活权限', () {
      final manifestFile = File('android/app/src/main/AndroidManifest.xml');
      expect(manifestFile.existsSync(), isTrue);
      final content = manifestFile.readAsStringSync();

      expect(content, contains('android:label="MindfulRun"'));
      expect(content, contains('android.permission.ACTIVITY_RECOGNITION'));
      expect(content, contains('android.permission.FOREGROUND_SERVICE'));
      expect(content, contains('android.permission.FOREGROUND_SERVICE_MEDIA_PLAYBACK'));
      expect(content, contains('android.permission.WAKE_LOCK'));
      expect(content, contains('android.permission.VIBRATE'));
      expect(content, contains('android.permission.INTERNET'));
    });
  });

  group('Phase 7: App Store ASO 发行资产与文案矩阵校验', () {
    test('1. 中文 ASO 上架文案 (app_store_listing_zh.md) 字符长度与结构规范', () {
      final zhFile = File('assets/metadata/app_store_listing_zh.md');
      expect(zhFile.existsSync(), isTrue);
      final text = zhFile.readAsStringSync();

      expect(text, contains('MindfulRun · 正念音景慢跑'));
      expect(text, contains('身体即乐器，让步伐与自然同频'));
      expect(text, contains('四轨自适应步频声学引擎'));
      expect(text, contains('4 阶音景生态演化树'));
      expect(text, contains('休眠静养模式 (Gentle Pause)'));
      expect(text, contains('今日频率黑胶日签'));
      expect(text, contains('MindfulRun Plus 订阅会员'));

      // 提取名称与副标题长度校验
      final nameRegex = RegExp(r'`(MindfulRun · [^`]+)`');
      final nameMatch = nameRegex.firstMatch(text);
      expect(nameMatch, isNotNull);
      expect(nameMatch!.group(1)!.length, lessThanOrEqualTo(30));

      final subtitleRegex = RegExp(r'`(身体即乐器[^`]+)`');
      final subtitleMatch = subtitleRegex.firstMatch(text);
      expect(subtitleMatch, isNotNull);
      expect(subtitleMatch!.group(1)!.length, lessThanOrEqualTo(30));
    });

    test('2. 英文 ASO 上架文案 (app_store_listing_en.md) 字符长度与结构规范', () {
      final enFile = File('assets/metadata/app_store_listing_en.md');
      expect(enFile.existsSync(), isTrue);
      final text = enFile.readAsStringSync();

      expect(text, contains('MindfulRun: Mindful Running'));
      expect(text, contains('Pace as Music. Breathe & Run.'));
      expect(text, contains('4-Stem Adaptive Audio Engine'));
      expect(text, contains('4-Stage Soundscape Evolution Tree'));
      expect(text, contains('Gentle Pause'));
      expect(text, contains('Vinyl Frequency Card'));
      expect(text, contains('MINDFULRUN PLUS SUBSCRIPTION'));

      // 名称与副标题长度校验
      final nameRegex = RegExp(r'`(MindfulRun: [^`]+)`');
      final nameMatch = nameRegex.firstMatch(text);
      expect(nameMatch, isNotNull);
      expect(nameMatch!.group(1)!.length, lessThanOrEqualTo(30));

      final subtitleRegex = RegExp(r'`(Pace as Music[^`]+)`');
      final subtitleMatch = subtitleRegex.firstMatch(text);
      expect(subtitleMatch, isNotNull);
      expect(subtitleMatch!.group(1)!.length, lessThanOrEqualTo(30));
    });

    test('3. 5 张核心宣传截图脚本 (screenshot_scripts.md) 覆盖完整', () {
      final scriptFile = File('assets/metadata/screenshot_scripts.md');
      expect(scriptFile.existsSync(), isTrue);
      final text = scriptFile.readAsStringSync();

      // 5 张核心脚本验证
      expect(text, contains('截图 1：当下心流盲操'));
      expect(text, contains('截图 2：4阶音景生态演化'));
      expect(text, contains('截图 3：黑胶日签与高光音画导出'));
      expect(text, contains('截图 4：克制透明订阅墙'));
      expect(text, contains('截图 5：情境桌面小组件与微习惯'));

      // 英文对照标题验证
      expect(text, contains('Body as Instrument · Soundscapes Synced to Cadence'));
      expect(text, contains('Evolving Soundscapes · Grow with Every Step'));
      expect(text, contains('Frequency Vinyl Card · Relive 15s Flow Moments'));
      expect(text, contains('Transparent 7-Day Trial · Cancel Anytime'));
      expect(text, contains('Sunset Countdown & Weekly Drops · Zero Guilt'));
    });

    test('4. 隐私政策与使用条款静态页面完整就绪 (Markdown & HTML)', () {
      final privacyMd = File('assets/metadata/privacy_policy.md');
      final privacyHtml = File('assets/metadata/privacy_policy.html');
      final termsMd = File('assets/metadata/terms_of_use.md');
      final termsHtml = File('assets/metadata/terms_of_use.html');

      expect(privacyMd.existsSync(), isTrue);
      expect(privacyHtml.existsSync(), isTrue);
      expect(termsMd.existsSync(), isTrue);
      expect(termsHtml.existsSync(), isTrue);

      final privacyContent = privacyMd.readAsStringSync();
      expect(privacyContent, contains('本地优先 (Local-First)'));
      expect(privacyContent, contains('Apple HealthKit'));
      expect(privacyContent, contains('support@mindfulrun.app'));

      final termsContent = termsMd.readAsStringSync();
      expect(termsContent, contains('健康免责声明'));
      expect(termsContent, contains('MindfulRun Plus 订阅服务'));
      expect(termsContent, contains('7 天全功能免费试用'));
      expect(termsContent, contains('自动续期条款'));
      expect(termsContent, contains('取消订阅'));
    });
  });
}
