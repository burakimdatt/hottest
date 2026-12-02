import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hottest_binding/hottest_binding.dart';

void main() {
  HottestBinding.ensureInitialized();

  testWidgets('testWidgets runs without the semantics tree', (tester) async {
    await tester.pumpWidget(const Text('hi', textDirection: TextDirection.ltr));

    expect(tester.binding.renderViews.single.owner!.semanticsOwner, isNull);
  });

  testWidgets('a test that reads semantics gets them', (tester) async {
    await tester.pumpWidget(const Text('hi', textDirection: TextDirection.ltr));

    expect(tester.getSemantics(find.text('hi')).label, 'hi');
    expect(find.bySemanticsLabel('hi'), findsOneWidget);
  });

  testWidgets('a test that asks for semantics in its body gets them', (tester) async {
    await tester.pumpWidget(const Text('hi', textDirection: TextDirection.ltr));
    // No frame between: testWidgets would have built the tree in the last one.
    final handle = tester.ensureSemantics();

    expect(tester.getSemantics(find.text('hi')).label, 'hi');
    handle.dispose();
  });
}
