# hottest_binding

A drop-in replacement for the binding `testWidgets` runs on, which spends less CPU on every widget test.

[hottest](https://github.com/passsy/hottest) makes scheduling and compiling tests faster, but doesn't save a single CPU cycle while a test runs.
This binding does: it leaves out work of `AutomatedTestWidgetsFlutterBinding` that no test can see.
It works with `flutter test` and `hottest` alike, and needs no change to almost every test, see [semantics](#semantics-until-a-test-reads-them).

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

### Semantics until a test reads them

`testWidgets` keeps the semantics tree up to date in every frame, which takes about a tenth of the CPU of widget tests, and most tests never read it.
The binding builds the tree only when a test asks for it, through `tester.getSemantics`, `tester.semantics`, `find.bySemanticsLabel` or `tester.ensureSemantics()`, and keeps it up to date from then on.

`find.semantics`, `meetsGuideline` and a raw `debugSemantics` don't ask first, and see no tree.
Enabling semantics also schedules a frame, which some tests rely on by accident.
Such a test calls `tester.ensureSemantics()` at its start, and disposes the handle at the end of its body:

```dart
testWidgets('meets the tap target guideline', (tester) async {
  final semantics = tester.ensureSemantics();
  await tester.pumpWidget(const MyApp());
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  semantics.dispose();
});
```

## Results

Test CPU of whole test suites, summed over all tests, with `hottest`, the binding on against `HOTTEST_BINDING_OFF`, two runs each.

| App | Tests | Without | With | Saved | Tests that need `tester.ensureSemantics()` |
| --- | ---: | ---: | ---: | ---: | ---: |
| [wger](https://github.com/wger-project/flutter) | 2,200 | 87.8 s, 85.5 s | 73.2 s, 68.1 s | 18% | 1 |
| [zulip](https://github.com/zulip/zulip-flutter) | 3,925 | 95.0 s, 97.1 s | 86.8 s, 86.8 s | 10% | 2 |
| [mhabit](https://github.com/FriesI23/mhabit) | 2,669 | 200.5 s, 216.2 s | 171.9 s, 186.5 s | 14% | 0 |
