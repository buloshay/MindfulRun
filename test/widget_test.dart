import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindful_run/app.dart';

void main() {
  testWidgets('MindfulRun 首屏与呼吸球体烟雾测试', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MindfulRunApp(),
      ),
    );

    // 等待初始化渲染
    await tester.pump();

    // 验证核心组件渲染
    expect(find.text('《 暮色森林 · 第 3 阶 》'), findsOneWidget);
    expect(find.text('起跑 Flow'), findsOneWidget);
    expect(find.text('声音 Scapes'), findsOneWidget);
    expect(find.text('记录 Sanctuary'), findsOneWidget);
    expect(find.text('此刻感觉如何？'), findsOneWidget);
  });
}
