import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// The binding `testWidgets` runs on, minus work no test sees.
///
/// Install it in `test/flutter_test_config.dart`:
///
/// ```dart
/// Future<void> testExecutable(FutureOr<void> Function() testMain) async {
///   HottestBinding.ensureInitialized();
///   await testMain();
/// }
/// ```
///
/// With the environment variable `HOTTEST_NO_SEMANTICS` set, which
/// `hottest --no-semantics` sets, `testWidgets` runs without the semantics
/// tree, see [ensureSemantics].
///
/// With the environment variable `HOTTEST_BINDING_OFF` set it does what
/// [AutomatedTestWidgetsFlutterBinding] does, to tell whether a test fails
/// because of it.
class HottestBinding extends AutomatedTestWidgetsFlutterBinding {
  /// The current [HottestBinding], created by [ensureInitialized].
  static HottestBinding get instance => BindingBase.checkInstance(_instance);
  static HottestBinding? _instance;

  /// Creates the binding unless one exists, and returns it.
  static HottestBinding ensureInitialized() {
    if (_instance == null) {
      HottestBinding();
    }
    return instance;
  }

  @override
  void initInstances() {
    super.initInstances();
    _instance = this;
  }

  static final bool _off = Platform.environment.containsKey('HOTTEST_BINDING_OFF');
  static final bool _noSemantics = !_off && Platform.environment.containsKey('HOTTEST_NO_SEMANTICS');

  /// Defers the semantics tree `testWidgets` asks for in every test, when
  /// `HOTTEST_NO_SEMANTICS` is set, until the test reads [semanticsEnabled].
  ///
  /// Keeping the tree up to date in every frame takes 6-12% of the CPU of
  /// widget tests, and most tests never read it. `tester.getSemantics`,
  /// `tester.semantics` and `find.bySemanticsLabel` ask [semanticsEnabled]
  /// first, which builds the tree. `find.semantics`, `meetsGuideline` and
  /// `debugSemantics` don't, and need `tester.ensureSemantics()` in the test.
  @override
  SemanticsHandle ensureSemantics() {
    if (_noSemantics) {
      if (_isTestWidgetsDefault()) {
        return _deferredSemantics = _DeferredSemanticsHandle(this);
      }
    }
    return _enableSemantics();
  }

  /// A semantics handle, with the tree built at once when it turns semantics
  /// on, as a test reads it right away. With `testWidgets` building it in
  /// every frame, it is always there.
  SemanticsHandle _enableSemantics() {
    final wasEnabled = super.semanticsEnabled;
    // Before the handle, which schedules a frame for the new tree.
    final treeIsDirty = hasScheduledFrame;
    final handle = super.ensureSemantics();
    if (!wasEnabled) {
      // Only on the tree of the last frame. A frame that is drawn or due ends
      // with its own flush, and the tree may not be laid out before it.
      if (schedulerPhase == SchedulerPhase.idle) {
        if (!treeIsDirty) {
          rootPipelineOwner.flushSemantics();
        }
      }
    }
    return handle;
  }

  _DeferredSemanticsHandle? _deferredSemantics;

  @override
  bool get semanticsEnabled {
    final deferred = _deferredSemantics;
    if (deferred != null) {
      // Before the handle, whose listeners ask again.
      _deferredSemantics = null;
      deferred._handle = _enableSemantics();
    }
    return super.semanticsEnabled;
  }

  /// [semanticsEnabled] without building a deferred tree, for the pipeline.
  bool get _semanticsEnabledNow => super.semanticsEnabled;

  /// Whether `testWidgets` asks for semantics, which it does just before it
  /// runs the test body, through `WidgetController.ensureSemantics`.
  bool _isTestWidgetsDefault() {
    if (inTest) {
      return false;
    }
    final frames = StackTrace.current.toString().split('\n').take(5);
    return frames.any((frame) => frame.contains('testWidgets.') && frame.contains('widget_tester.dart'));
  }

  @override
  PipelineOwner createRootPipelineOwner() {
    if (_off) {
      return super.createRootPipelineOwner();
    }
    return _RootPipelineOwner(this);
  }

  /// The elements rebuilt since the last frame, while [_trackRebuilds] runs.
  final List<Element> _rebuilt = [];

  @override
  void attachToBuildOwner(RootWidget widget) {
    // The first pumpWidget builds the tree here, outside of a frame.
    _whileTrackingRebuilds(() => super.attachToBuildOwner(widget));
  }

  @override
  void drawFrame() {
    try {
      _whileTrackingRebuilds(super.drawFrame);
    } finally {
      _rebuilt.clear();
    }
  }

  void _whileTrackingRebuilds(VoidCallback body) {
    // A test that tracks rebuilds itself, like the widget inspector, keeps its
    // callback, and its frames rasterize snapshots as before.
    if (_off || debugOnRebuildDirtyWidget != null) {
      body();
      return;
    }
    debugOnRebuildDirtyWidget = _trackRebuilds;
    try {
      body();
    } finally {
      debugOnRebuildDirtyWidget = null;
    }
  }

  void _trackRebuilds(Element element, bool builtOnce) {
    _rebuilt.add(element);
  }

  /// Keeps every [SnapshotWidget] built since the last paint from snapshotting.
  void _beforePaint() {
    for (final element in _rebuilt) {
      if (element.mounted) {
        element.visitChildren(_findSnapshotWidgets);
      }
    }
    _rebuilt.clear();
  }

  /// Looks at what an element built, down to the next element that builds
  /// for itself, which [_trackRebuilds] sees when it does.
  void _findSnapshotWidgets(Element element) {
    final widget = element.widget;
    if (widget is SnapshotWidget) {
      _forbidSnapshots(widget.controller);
    }
    if (element is! ComponentElement) {
      element.visitChildren(_findSnapshotWidgets);
    }
  }
}

final class _RootPipelineOwner extends PipelineOwner {
  _RootPipelineOwner(this._binding) : super(onSemanticsUpdate: (_) {});

  final HottestBinding _binding;

  @override
  void flushPaint() {
    _binding._beforePaint();
    super.flushPaint();
  }

  @override
  void attach(PipelineManifold manifold) {
    // The pipeline owners below get the manifold of this one. They create
    // their semantics owner by it, which must not build a deferred tree.
    super.attach(_Manifold(manifold, _binding));
  }
}

final class _Manifold implements PipelineManifold {
  _Manifold(this._manifold, this._binding);

  final PipelineManifold _manifold;
  final HottestBinding _binding;

  @override
  bool get semanticsEnabled => _binding._semanticsEnabledNow;

  @override
  void requestVisualUpdate() => _manifold.requestVisualUpdate();

  @override
  void addListener(VoidCallback listener) => _manifold.addListener(listener);

  @override
  void removeListener(VoidCallback listener) => _manifold.removeListener(listener);
}

/// The snapshot controllers already kept from snapshotting.
final Expando<bool> _noSnapshots = Expando();

/// Keeps a [SnapshotWidget] painting its child directly instead of through an
/// image.
///
/// The page transitions of Android, zoom and fade forwards, snapshot the route
/// on every frame of the transition. In flutter_tester that image is
/// rasterized in software, at the size of the test view times its pixel
/// ratio, 2400x1800 pixels by default, on the thread that runs the test. It
/// looks the same as painting the route directly, which the transitions do on
/// the web.
void _forbidSnapshots(SnapshotController controller) {
  if (_noSnapshots[controller] != null) {
    return;
  }
  _noSnapshots[controller] = true;
  void forbid() {
    if (controller.allowSnapshotting) {
      controller.allowSnapshotting = false;
    }
  }

  controller.addListener(forbid);
  forbid();
}

/// The semantics handle of `testWidgets`, which only holds a real one once
/// the test asked for semantics.
class _DeferredSemanticsHandle implements SemanticsHandle {
  _DeferredSemanticsHandle(this._binding);

  final HottestBinding _binding;
  SemanticsHandle? _handle;

  @override
  void dispose() {
    if (identical(_binding._deferredSemantics, this)) {
      _binding._deferredSemantics = null;
    }
    _handle?.dispose();
    _handle = null;
  }
}
