import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_overview/domain/outfit_view.dart';
import 'package:student_overview/features/home/widgets/outfit_mannequin.dart';

/// R17 W3：不依赖照片的人体模型（分类样式 / 颜色 / 名称 / 徽标 / 长按与拖入）。
void main() {
  OutfitPartView part(
    String id,
    String name,
    OutfitPartSlot slot, {
    String category = 'other',
    String? color,
    String sleeve = 'long',
    int warmth = 5,
    bool optional = false,
  }) =>
      OutfitPartView(
        id: id,
        name: name,
        slot: slot,
        category: category,
        color: color,
        sleeve: sleeve,
        warmth: warmth,
        isOptional: optional,
      );

  OutfitView viewOf(List<OutfitPartView> parts) => OutfitView(
        parts: parts,
        fitLabel: '刚刚好',
        windScale: 2,
        precipProb: 0,
        isPe: false,
        feels: 10,
        showFeels: false,
      );

  Future<void> pump(
    WidgetTester tester,
    OutfitMannequin mannequin,
  ) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(child: mannequin),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> dragTo(
    WidgetTester tester,
    Offset from,
    Offset to,
  ) async {
    final gesture = await tester.startGesture(from);
    await tester.pump(const Duration(milliseconds: 60));
    await gesture.moveTo(to);
    await tester.pump(const Duration(milliseconds: 120));
    await gesture.up();
    await tester.pumpAndSettle();
  }

  testWidgets('无衣物显示人形与三个占位；有衣物时对应部位出现、占位消失', (tester) async {
    await pump(tester, OutfitMannequin(view: viewOf(const [])));
    expect(find.byKey(const Key('mannequin-placeholder-upperInner')), findsOneWidget);
    expect(find.byKey(const Key('mannequin-placeholder-lower')), findsOneWidget);
    expect(find.byKey(const Key('mannequin-placeholder-shoe')), findsOneWidget);
    expect(find.text('未选上身'), findsOneWidget);
    expect(find.text('未选下装'), findsOneWidget);
    expect(find.text('未选鞋'), findsOneWidget);

    final filled = viewOf([
      part('c1', '保暖秋衣', OutfitPartSlot.upperInner, category: 'top'),
      part('c2', '厚羽绒服', OutfitPartSlot.upperOuter,
          category: 'coat', warmth: 10),
      part('c3', '厚裤子', OutfitPartSlot.lowerOuter, category: 'pants'),
      part('c4', '运动鞋', OutfitPartSlot.shoe, category: 'running'),
    ]);
    await pump(tester, OutfitMannequin(view: filled));
    expect(find.byKey(const Key('mannequin-placeholder-upperInner')), findsNothing);
    expect(find.byKey(const Key('mannequin-placeholder-lower')), findsNothing);
    expect(find.byKey(const Key('mannequin-placeholder-shoe')), findsNothing);
    expect(find.byKey(const Key('mannequin-shape-c1')), findsOneWidget);
    expect(find.byKey(const Key('mannequin-shape-c2')), findsOneWidget);
    expect(find.byKey(const Key('mannequin-shape-c3')), findsOneWidget);
    expect(find.byKey(const Key('mannequin-shape-c4')), findsOneWidget);
    expect(find.byKey(const Key('mannequin-part-c1')), findsOneWidget);
    expect(find.byKey(const Key('mannequin-target-c2')), findsOneWidget);
  });

  test('分类样式：短袖/长袖/卫衣/外套/羽绒/冲锋衣/短裤/长裤/裙/连衣裙/鞋/帽/围巾/手套/墨镜', () {
    expect(
      mannequinStyleOf(part('a', '短袖', OutfitPartSlot.upperInner,
          category: 'top', sleeve: 'short')),
      MannequinStyle.shortSleeve,
    );
    expect(
      mannequinStyleOf(part('a', '长袖', OutfitPartSlot.upperInner,
          category: 'top', sleeve: 'long')),
      MannequinStyle.longSleeve,
    );
    expect(
      mannequinStyleOf(part('a', '灰色卫衣', OutfitPartSlot.upperInner,
          category: 'top')),
      MannequinStyle.hoodie,
    );
    expect(
      mannequinStyleOf(part('a', '薄外套', OutfitPartSlot.upperOuter,
          category: 'coat', warmth: 5)),
      MannequinStyle.coat,
    );
    expect(
      mannequinStyleOf(part('a', '厚羽绒服', OutfitPartSlot.upperOuter,
          category: 'coat', warmth: 10)),
      MannequinStyle.puffer,
    );
    expect(
      mannequinStyleOf(part('a', '冲锋衣', OutfitPartSlot.upperShell,
          category: 'coat')),
      MannequinStyle.shell,
    );
    expect(
      mannequinStyleOf(part('a', '短裤', OutfitPartSlot.lowerOuter,
          category: 'pants')),
      MannequinStyle.shorts,
    );
    expect(
      mannequinStyleOf(part('a', '牛仔裤', OutfitPartSlot.lowerOuter,
          category: 'pants')),
      MannequinStyle.pants,
    );
    expect(
      mannequinStyleOf(part('a', '格子裙', OutfitPartSlot.lowerOuter,
          category: 'skirt')),
      MannequinStyle.skirt,
    );
    expect(
      mannequinStyleOf(part('a', '碎花连衣裙', OutfitPartSlot.upperInner,
          category: 'dress')),
      MannequinStyle.dress,
    );
    expect(
      mannequinStyleOf(part('a', '雨靴', OutfitPartSlot.shoe,
          category: 'rainBoot')),
      MannequinStyle.shoe,
    );
    expect(
      mannequinStyleOf(part('a', '棉帽', OutfitPartSlot.head,
          category: 'hat')),
      MannequinStyle.hat,
    );
    expect(
      mannequinStyleOf(part('a', '围巾', OutfitPartSlot.accessory,
          category: 'scarf')),
      MannequinStyle.scarf,
    );
    expect(
      mannequinStyleOf(part('a', '手套', OutfitPartSlot.accessory,
          category: 'gloves')),
      MannequinStyle.gloves,
    );
    expect(
      mannequinStyleOf(part('a', '墨镜', OutfitPartSlot.head,
          category: 'sunglasses')),
      MannequinStyle.sunglasses,
    );
  });

  test('颜色：hex、中文色名优先；没记/认不出按分类兜底且稳定', () {
    expect(
      mannequinColorOf(part('a', 'x', OutfitPartSlot.upperOuter,
          category: 'coat', color: '#336699')),
      const Color(0xFF336699),
    );
    expect(
      mannequinColorOf(part('a', 'x', OutfitPartSlot.upperOuter,
          category: 'coat', color: '藏青色')),
      const Color(0xFF1B2A4A),
    );
    final fallbackCoat = mannequinColorOf(
      part('a', 'x', OutfitPartSlot.upperOuter, category: 'coat'),
    );
    final fallbackCoat2 = mannequinColorOf(
      part('b', 'y', OutfitPartSlot.upperOuter,
          category: 'coat', color: '认不出的颜色'),
    );
    expect(fallbackCoat, fallbackCoat2);
    final short = mannequinColorOf(
      part('a', 'x', OutfitPartSlot.upperInner,
          category: 'top', sleeve: 'short'),
    );
    final long = mannequinColorOf(
      part('a', 'x', OutfitPartSlot.upperInner,
          category: 'top', sleeve: 'long'),
    );
    expect(short, isNot(long), reason: '同分类一个样式+颜色，不同分类可区分');
    expect(
      mannequinColorOf(part('a', 'x', OutfitPartSlot.shoe, category: 'rainBoot')),
      isNot(mannequinColorOf(part('a', 'x', OutfitPartSlot.shoe, category: 'sandal'))),
    );
  });

  testWidgets('名称可通过 Tooltip/Semantics 访问；渲染色块取解析后的颜色', (tester) async {
    final semantics = tester.ensureSemantics();
    final outer = part('c2', '厚羽绒服', OutfitPartSlot.upperOuter,
        category: 'coat', warmth: 10, color: '#336699');
    await pump(
      tester,
      OutfitMannequin(
        view: viewOf([
          part('c1', '保暖秋衣', OutfitPartSlot.upperInner, category: 'top'),
          outer,
          part('c3', '厚裤子', OutfitPartSlot.lowerOuter, category: 'pants'),
          part('c4', '运动鞋', OutfitPartSlot.shoe, category: 'running'),
          part('c5', '墨镜', OutfitPartSlot.head,
              category: 'sunglasses', optional: true),
          part('c6', '围巾', OutfitPartSlot.accessory, category: 'scarf'),
        ]),
      ),
    );
    expect(find.bySemanticsLabel('上身外层：厚羽绒服'), findsOneWidget);
    expect(find.bySemanticsLabel('上身内层：保暖秋衣'), findsOneWidget);
    expect(find.bySemanticsLabel('帽子/墨镜：墨镜'), findsOneWidget);
    final shape = tester.widget<Container>(
      find.byKey(const Key('mannequin-shape-c2')),
    );
    final decoration = shape.decoration! as BoxDecoration;
    expect(decoration.color, const Color(0xFF336699));
    semantics.dispose();
  });

  testWidgets('待洗/晾晒徽标显示在对应部件上，并随数据源变化消失', (tester) async {
    final v = viewOf([
      part('c1', '保暖秋衣', OutfitPartSlot.upperInner, category: 'top'),
      part('c2', '厚羽绒服', OutfitPartSlot.upperOuter, category: 'coat'),
      part('c3', '厚裤子', OutfitPartSlot.lowerOuter, category: 'pants'),
      part('c4', '运动鞋', OutfitPartSlot.shoe, category: 'running'),
    ]);
    await pump(
      tester,
      OutfitMannequin(
        view: v,
        badgeFor: (id) => id == 'c2' ? '待洗' : null,
      ),
    );
    expect(find.byKey(const Key('mannequin-badge-c2')), findsOneWidget);
    expect(find.text('待洗'), findsOneWidget);
    expect(find.byKey(const Key('mannequin-badge-c1')), findsNothing);

    await pump(
      tester,
      OutfitMannequin(
        view: v,
        badgeFor: (id) => id == 'c2' ? '晾晒中（剩 2 天）' : null,
      ),
    );
    expect(find.text('晾晒中（剩 2 天）'), findsOneWidget);
    expect(find.text('待洗'), findsNothing);

    await pump(tester, OutfitMannequin(view: v));
    expect(find.byKey(const Key('mannequin-badge-c2')), findsNothing);
  });

  testWidgets('长按部件回调对应 part；锁定时仍可长按（由外层给中文提示）', (tester) async {
    final c2 = part('c2', '厚羽绒服', OutfitPartSlot.upperOuter,
        category: 'coat', warmth: 10);
    final v = viewOf([
      part('c1', '保暖秋衣', OutfitPartSlot.upperInner, category: 'top'),
      c2,
      part('c3', '厚裤子', OutfitPartSlot.lowerOuter, category: 'pants'),
      part('c4', '运动鞋', OutfitPartSlot.shoe, category: 'running'),
    ]);
    final pressed = <OutfitPartView>[];
    await pump(
      tester,
      OutfitMannequin(view: v, onPartLongPress: pressed.add),
    );
    await tester.longPress(find.byKey(const Key('mannequin-part-c2')));
    await tester.pumpAndSettle();
    expect(pressed.map((p) => p.id), ['c2']);

    await pump(
      tester,
      OutfitMannequin(
        view: v,
        locked: true,
        onPartLongPress: pressed.add,
      ),
    );
    await tester.longPress(find.byKey(const Key('mannequin-part-c1')));
    await tester.pumpAndSettle();
    expect(pressed.map((p) => p.id), ['c2', 'c1']);
  });

  testWidgets('备选拖到对应部件松手才回调；拖到别处/别的部位不生效', (tester) async {
    final target = part('c2', '厚羽绒服', OutfitPartSlot.upperOuter,
        category: 'coat', warmth: 10);
    final v = viewOf([
      part('c1', '保暖秋衣', OutfitPartSlot.upperInner, category: 'top'),
      target,
      part('c3', '厚裤子', OutfitPartSlot.lowerOuter, category: 'pants'),
      part('c4', '运动鞋', OutfitPartSlot.shoe, category: 'running'),
    ]);
    final accepted = <(String, String)>[];
    final candidate = OutfitCandidate(
      targetPartId: 'c2',
      part: part('c9', '薄外套', OutfitPartSlot.upperOuter,
          category: 'coat', warmth: 5),
    );
    await pump(
      tester,
      OutfitMannequin(
        view: v,
        onCandidateAccepted: (t, c) => accepted.add((t.id, c.part.id)),
      ),
    );

    // 在目标部件上放一个真实 Draggable，再拖到目标。
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              SizedBox(
                height: 40,
                child: Draggable<OutfitCandidate>(
                  data: candidate,
                  feedback: const SizedBox(width: 40, height: 20),
                  child: Container(
                    key: Key('test-candidate'),
                    width: 40,
                    height: 20,
                    color: Colors.blue,
                  ),
                ),
              ),
              Expanded(
                child: Center(
                  child: OutfitMannequin(
                    view: v,
                    onCandidateAccepted: (t, c) =>
                        accepted.add((t.id, c.part.id)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await dragTo(
      tester,
      tester.getCenter(find.byKey(const Key('test-candidate'))),
      tester.getCenter(find.byKey(const Key('mannequin-target-c4'))),
    );
    expect(accepted, isEmpty, reason: '目标部位不匹配不接受');
    await dragTo(
      tester,
      tester.getCenter(find.byKey(const Key('test-candidate'))),
      tester.getCenter(find.byKey(const Key('mannequin-target-c2'))),
    );
    expect(accepted, [('c2', 'c9')]);
  });

  testWidgets('锁定时显示已锁定且不接受拖入；高亮当前替换目标', (tester) async {
    final target = part('c2', '厚羽绒服', OutfitPartSlot.upperOuter,
        category: 'coat', warmth: 10);
    final v = viewOf([
      part('c1', '保暖秋衣', OutfitPartSlot.upperInner, category: 'top'),
      target,
      part('c3', '厚裤子', OutfitPartSlot.lowerOuter, category: 'pants'),
      part('c4', '运动鞋', OutfitPartSlot.shoe, category: 'running'),
    ]);
    final accepted = <String>[];
    await pump(
      tester,
      OutfitMannequin(
        view: v,
        highlightPartId: 'c2',
        onCandidateAccepted: (t, c) => accepted.add(t.id),
      ),
    );
    expect(find.byKey(const Key('mannequin-drop-highlight')), findsOneWidget);
    expect(find.byKey(const Key('mannequin-lock-chip')), findsNothing);

    await pump(
      tester,
      OutfitMannequin(
        view: v,
        locked: true,
        onCandidateAccepted: (t, c) => accepted.add(t.id),
      ),
    );
    expect(find.byKey(const Key('mannequin-lock-chip')), findsOneWidget);
    expect(find.text('已锁定'), findsOneWidget);

    final candidate = OutfitCandidate(
      targetPartId: 'c2',
      part: part('c9', '薄外套', OutfitPartSlot.upperOuter,
          category: 'coat', warmth: 5),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              SizedBox(
                height: 40,
                child: Draggable<OutfitCandidate>(
                  data: candidate,
                  feedback: const SizedBox(width: 40, height: 20),
                  child: Container(
                    key: Key('test-candidate-locked'),
                    width: 40,
                    height: 20,
                    color: Colors.blue,
                  ),
                ),
              ),
              Expanded(
                child: Center(
                  child: OutfitMannequin(
                    view: v,
                    locked: true,
                    onCandidateAccepted: (t, c) => accepted.add(t.id),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await dragTo(
      tester,
      tester.getCenter(find.byKey(const Key('test-candidate-locked'))),
      tester.getCenter(find.byKey(const Key('mannequin-target-c2'))),
    );
    expect(accepted, isEmpty, reason: '锁定时替换入口不接受拖入');
  });
}
