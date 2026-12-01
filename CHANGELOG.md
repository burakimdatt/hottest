# Changelog

## Unreleased

- `--no-semantics` runs `testWidgets` without the semantics tree, when the project installs `HottestBinding` from the new [hottest_binding](hottest_binding) package.
  It saved 9% of the test CPU of wger.

## 0.1.0

- First release.
  Runs the tests of a Flutter or Dart project in warm workers, with the same outcome as `flutter test` and `dart test`.
- Compiles one entrypoint for all test files, incrementally, and caches the kernel and one kernel per package in `~/.cache/hottest`.
- Runs the tests that failed last time first, and the longest files first.
- `--watch` hot reloads saved files into the warm workers and reruns the selected tests.
- Replays a failed test in a fresh worker and reports tests that depend on state other tests left behind.
- Supports sharding, randomized order, JSON and JUnit reports, and coverage.
- Released as a native executable for macOS, Linux and Windows, installed by `install.sh` and `install.ps1`. `--version` prints the version.
- Reads the test files with the analyzer the project has, in a process of its own, so hottest itself depends on no analyzer.
