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

    expect(tester.binding.semanticsEnabled, isFalse);
  });

  testWidgets('a test that asks for semantics in its body gets them', skip: skip, (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(const Text('hi', textDirection: TextDirection.ltr));

    expect(tester.getSemantics(find.text('hi')).label, 'hi');
    handle.dispose();
  });
}
