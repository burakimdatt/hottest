# hottest_binding

A drop-in replacement for the binding `testWidgets` runs on, which spends less CPU on every widget test.

[hottest](https://github.com/passsy/hottest) makes scheduling and compiling tests faster, but doesn't save a single CPU cycle while a test runs.
This binding does: it leaves out work of `AutomatedTestWidgetsFlutterBinding` that no test can see.
It works with `flutter test` and `hottest` alike, and needs no change to a test.

## Install

```bash
flutter pub add dev:hottest_binding
```

Install it in `test/flutter_test_config.dart`, before the tests run:

```dart
import 'dart:async';

import 'package:hottest_binding/hottest_binding.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  HottestBinding.ensureInitialized();
  await testMain();
}
```

When a test fails with it and passes without, run it with the environment variable `HOTTEST_BINDING_OFF` set, and the binding does what Flutter's does.
Please [open an issue](https://github.com/passsy/hottest/issues) for it.

## What it leaves out

### Snapshots of page transitions

Android's page transitions, zoom and fade forwards, paint the route into an image on every frame of the transition, with a `SnapshotWidget`.
`flutter_tester` rasterizes that image in software, at 2400x1800 pixels for the default test view, on the thread that runs the test.
The binding keeps every `SnapshotWidget` painting its child directly, which looks the same and is what the transitions do on the web.

### Semantics, with `--no-semantics`

`testWidgets` keeps the semantics tree up to date in every frame, which takes 6-9% of the CPU of widget tests, and most tests never read it.
With `hottest --no-semantics`, or the environment variable `HOTTEST_NO_SEMANTICS` set for `flutter test`, the binding runs every `testWidgets` like `semanticsEnabled: false`.
A test that reads semantics calls `tester.ensureSemantics()` in its body and gets them.

It's a flag because it changes what a test sees: `find.semantics`, `meetsGuideline` and `tester.getSemantics` fail without the tree, and enabling semantics schedules a frame some tests rely on by accident.

## Results

Test CPU of whole test suites, summed over all tests, with `hottest`, the binding on against `HOTTEST_BINDING_OFF`.
Every test has the same outcome in both.

| App | Tests | Without | With | Saved |
| --- | ---: | ---: | ---: | ---: |
| [wger](https://github.com/wger-project/flutter) | 2,200 | 79.2 s | 68.4 s | 14% |

With `--no-semantics` on top:

| App | Tests | Without | With | Saved | Tests that need semantics |
| --- | ---: | ---: | ---: | ---: | ---: |
| [wger](https://github.com/wger-project/flutter) | 2,200 | 65.4 s | 59.2 s | 9% | 1 |
