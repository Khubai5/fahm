import 'package:fahm/core/i18n/strings.dart';
import 'package:fahm/features/path/path_model.dart';
import 'package:fahm/features/path/path_node_button.dart';
import 'package:fahm/features/path/winding_layout.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _t = Tr('x', 'x', 'x');
PathNode _lesson(String id) => PathNode(
  id: 'n-$id',
  unitId: 'u',
  kind: NodeKind.lesson,
  lessonId: id,
  lessonTitle: _t,
);
const _chest = PathNode(id: 'chest', unitId: 'u', kind: NodeKind.chest);

void main() {
  final nodes = [_lesson('a1'), _lesson('a2'), _chest, _lesson('a3')];

  test('new user: first lesson is current, everything else locked', () {
    final s = computeNodeStates(nodes, {});
    expect(s['n-a1'], NodeState.current);
    expect(s['n-a2'], NodeState.locked);
    expect(s['chest'], NodeState.locked);
    expect(s['n-a3'], NodeState.locked);
  });

  test('chest is reached once every lesson before it is done', () {
    final s = computeNodeStates(nodes, {'a1', 'a2'});
    expect(s['n-a1'], NodeState.done);
    expect(s['n-a2'], NodeState.done);
    expect(s['chest'], NodeState.available);
    expect(s['n-a3'], NodeState.current);
  });

  test(
    'a lesson completed out of order stays locked behind the current one',
    () {
      final s = computeNodeStates(nodes, {'a3'});
      expect(s['n-a1'], NodeState.current);
      expect(s['n-a3'], NodeState.locked);
    },
  );

  test('path winds left and right, never a straight line', () {
    const layout = WindingLayout(width: 400);
    final xs = [for (var i = 0; i < 6; i++) layout.centre(i, i).dx];
    expect(xs.any((x) => x < 200), isTrue);
    expect(xs.any((x) => x > 200), isTrue);
    expect(xs.toSet().length, greaterThan(2));
  });

  testWidgets('node icons show done, current and locked', (tester) async {
    Widget node(NodeState s) => PathNodeButton(
      node: _lesson('a1'),
      state: s,
      color: Colors.green,
      onTap: () {},
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Column(
          children: [
            node(NodeState.done),
            node(NodeState.current),
            node(NodeState.locked),
          ],
        ),
      ),
    );
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
    expect(find.byIcon(Icons.lock_rounded), findsOneWidget);
  });
}
