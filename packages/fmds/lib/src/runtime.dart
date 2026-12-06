import 'package:flutter/widgets.dart';
import 'package:flutter/scheduler.dart';
import 'engine.dart';
part 'engine_domain.dart';

void _reportRuntimeCleanup(VoidCallback action) {
  try {
    action();
  } catch (error, stack) {
    FlutterError.reportError(FlutterErrorDetails(exception: error, stack: stack,
        library: 'FMDS renderer lifecycle'));
  }
}

void _releaseRenderer(FMComponentRenderer renderer, {bool attached = true}) {
  if (attached) _reportRuntimeCleanup(renderer.detach);
  _reportRuntimeCleanup(renderer.dispose);
}

/// Owns one component renderer, not the shared engine.
class FMComponentRuntime extends ChangeNotifier {
  FMComponentRuntime({required this.kind, required FMEngine engine,
    FMComponentState state = const FMComponentState(),
    FMParameters parameters = const FMParameters(), TickerProvider? vsync, this.configureRenderer})
      : _state = state, _parameters = parameters {
    _renderer = _prepare(engine);
    _engine = engine;
    _ticker = vsync?.createTicker(_tick);
    _syncTicker();
  }

  final FMComponentKind kind;
  final void Function(FMComponentRenderer)? configureRenderer;
  late FMComponentRenderer _renderer;
  late FMEngine _engine;
  FMEngineDomainGraph? _domainGraph;

  void _checkIndependentSwitch(FMEngine target) {
    if (_domainGraph != null && !identical(target, _engine)) {
      throw StateError('Engine switch requires domain coordination');
    }
  }
  FMEngine get engine => _engine;

  /// Invalidates an outstanding asynchronous switch without changing state.
  void cancelEngineSwitch() { _switchGeneration++; }
  FMComponentState _state;
  FMParameters _parameters;
  bool _disposed = false;
  int _switchGeneration = 0;
  Ticker? _ticker;
  Duration _last = Duration.zero;

  bool get needsFrame {
    final renderer = _renderer;
    return !_disposed && renderer is FMAnimatedRenderer && renderer.needsFrame;
  }

  void _syncTicker() {
    final ticker = _ticker;
    if (ticker == null) return;
    if (needsFrame && !ticker.isActive) {
      _last = Duration.zero;
      ticker.start();
    } else if (!needsFrame && ticker.isActive) {
      ticker.stop();
    }
  }

  void _tick(Duration elapsed) {
    final seconds = (elapsed - _last).inMicroseconds / 1000000;
    _last = elapsed;
    advance(seconds);
  }

  /// Also supports hosts with their own frame clock.
  void advance(double seconds) {
    _checkAlive();
    final renderer = _renderer;
    if (renderer is FMAnimatedRenderer && renderer.needsFrame) {
      renderer.advance(seconds);
      _syncTicker();
      notifyListeners();
    } else {
      _syncTicker();
    }
  }

  FMComponentRenderer _prepare(FMEngine engine) {
    if (!engine.manifest.components.contains(kind)) {
      throw StateError('Unsupported component: $kind');
    }
    final renderer = engine.createRenderer(kind);
    var attached = false;
    try {
      renderer.attach();
      attached = true;
      configureRenderer?.call(renderer);
      renderer.update(_state, _parameters);
      return renderer;
    } catch (_) {
      _releaseRenderer(renderer, attached: attached);
      rethrow;
    }
  }

  /// Apply a host-specific configuration without replacing the renderer.
  void configure(void Function(FMComponentRenderer) action) {
    _checkAlive();
    action(_renderer);
    notifyListeners();
  }

  /// Refresh external renderer resources without replacing component state.
  void refreshResources() {
    _checkAlive();
    configureRenderer?.call(_renderer);
    notifyListeners();
  }

  void update(FMComponentState state, FMParameters parameters) {
    _checkAlive();
    _renderer.update(state, parameters);
    _state = state;
    _parameters = parameters;
    _syncTicker();
    notifyListeners();
  }

  /// The engine must already be initialized. Prepare before replacing.
  void replaceEngine(FMEngine engine) {
    _checkAlive();
    _checkIndependentSwitch(engine);
    final generation = ++_switchGeneration;
    if (identical(engine, _engine)) return;
    _commitEngine(engine, generation);
  }

  /// Initializes the target while the current renderer remains active.
  /// Returns false when superseded or disposed before the frame boundary.
  /// Initialization failures propagate without replacing the current renderer.
  Future<bool> switchEngine(FMEngine engine) async {
    _checkAlive();
    _checkIndependentSwitch(engine);
    final generation = ++_switchGeneration;
    if (identical(engine, _engine)) return true;
    if (!engine.manifest.components.contains(kind)) {
      throw StateError('Unsupported component: $kind');
    }
    await FMEngineInitialization.ensure(engine);
    if (_disposed || generation != _switchGeneration) return false;
    await SchedulerBinding.instance.endOfFrame;
    if (_disposed || generation != _switchGeneration) return false;
    return _commitEngine(engine, generation);
  }

  // Domain publication is complete before the runtime emits its notification.
  void _notifyDomainCommit() => notifyListeners();

  bool _commitEngine(FMEngine engine, int generation) {
    final next = _prepare(engine);
    if (_disposed || generation != _switchGeneration || _domainGraph != null) {
      _releaseRenderer(next);
      return false;
    }
    final previous = _renderer;
    _renderer = next;
    _engine = engine;
    _reportRuntimeCleanup(_syncTicker);
    _releaseRenderer(previous);
    if (!_disposed) notifyListeners();
    return true;
  }

  Size measure(BoxConstraints constraints, Size contentSize) {
    _checkAlive();
    return constraints.constrain(_renderer.measure(constraints, contentSize));
  }

  void paint(Canvas canvas, Size size, {void Function(FMComponentRenderer, Size)? configureLayout}) {
    _checkAlive();
    // Paint-local geometry only: no notifications or layout invalidation.
    configureLayout?.call(_renderer, size);
    _renderer.paint(canvas, size);
  }

  void _checkAlive() {
    if (_disposed) throw StateError('Component runtime disposed');
  }

  @override
  void dispose() {
    if (_disposed) return;
    _domainGraph?._removeRuntime(this);
    _disposed = true;
    _switchGeneration++;
    _ticker?.dispose();
    _ticker = null;
    try {
      _releaseRenderer(_renderer);
    } finally {
      super.dispose();
    }
  }
}
