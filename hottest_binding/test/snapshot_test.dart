import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hottest_binding/hottest_binding.dart';

void main() {
  HottestBinding.ensureInitialized();

  testWidgets('a SnapshotWidget of the first pumpWidget paints its child directly', (tester) async {
    final controller = SnapshotController(allowSnapshotting: true);
    addTearDown(controller.dispose);
    await tester.pumpWidget(SnapshotWidget(controller: controller, child: const SizedBox()));

    expect(controller.allowSnapshotting, isFalse);
  });

  testWidgets('a SnapshotWidget built later stays without a snapshot', (tester) async {
    final controller = SnapshotController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(SnapshotWidget(controller: controller, child: const SizedBox()));

    controller.allowSnapshotting = true;
    expect(controller.allowSnapshotting, isFalse);
  });
}
