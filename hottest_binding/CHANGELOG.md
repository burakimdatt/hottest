## 0.1.0

- **New** `HottestBinding`, a drop-in replacement for `AutomatedTestWidgetsFlutterBinding`, installed with `HottestBinding.ensureInitialized()` in `flutter_test_config.dart`
- **New** `SnapshotWidget` paints its child directly instead of rasterizing it into an image.
  Android's page transitions did that on every frame, which took 14% of the test CPU of the wger app.
- **New** `HOTTEST_BINDING_OFF` makes the binding do what Flutter's does, to tell whether a test fails because of it
