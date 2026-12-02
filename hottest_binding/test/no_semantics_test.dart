import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hottest_binding/hottest_binding.dart';

/// Runs with `HOTTEST_NO_SEMANTICS` set, which `hottest --no-semantics` sets.
void main() {
  HottestBinding.ensureInitialized();
  final skip = !Platform.environment.containsKey('HOTTEST_NO_SEMANTICS');

  testWidgets('testWidgets runs without the semantics tree', skip: skip, (tester) async {
    await tester.pumpWidget(const Text('hi', textDirection: TextDirection.ltr));

    expect(tester.binding.renderViews.single.owner!.semanticsOwner, isNull);
  });

  testWidgets('a test that reads semantics gets them', skip: skip, (tester) async {
    await tester.pumpWidget(const Text('hi', textDirection: TextDirection.ltr));

    expect(tester.getSemantics(find.text('hi')).label, 'hi');
    expect(find.bySemanticsLabel('hi'), findsOneWidget);
  });

  testWidgets('a test that asks for semantics in its body gets them', skip: skip, (tester) async {
    await tester.pumpWidget(const Text('hi', textDirection: TextDirection.ltr));
    // No frame between: testWidgets would have built the tree in the last one.
    final handle = tester.ensureSemantics();

    expect(tester.getSemantics(find.text('hi')).label, 'hi');
    handle.dispose();
  });
}
