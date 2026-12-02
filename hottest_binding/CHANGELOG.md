## 0.1.0

- **New** `HottestBinding`, a drop-in replacement for `AutomatedTestWidgetsFlutterBinding`, installed with `HottestBinding.ensureInitialized()` in `flutter_test_config.dart`
- **New** `SnapshotWidget` paints its child directly instead of rasterizing it into an image.
  Android's page transitions did that on every frame, which took 13% of the test CPU of the wger app.
- **New** `testWidgets` runs without the semantics tree until a test reads it, through `tester.getSemantics`, `tester.semantics`, `find.bySemanticsLabel` or `tester.ensureSemantics()`.
  `find.semantics`, `meetsGuideline` and raw `debugSemantics` reads need `tester.ensureSemantics()` at the start of the test.
- **New** `HOTTEST_BINDING_OFF` makes the binding do what Flutter's does, to tell whether a test fails because of it
