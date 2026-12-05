import 'package:flutter/scheduler.dart';

import 'motion_contract.dart';
import 'motion_controller.dart';
import 'motion_policy.dart';

/// A one-shot, asynchronous frame source. Cancelled callbacks must not fire.
abstract interface class FMMotionFrameSource {
  int requestFrame(void Function(Duration timestamp) callback);
  void cancelFrame(int id);
}

/// Uses Flutter transient frame callbacks, without owning a renderer or ticker.
class FMFlutterMotionFrameSource implements FMMotionFrameSource {
  const FMFlutterMotionFrameSource();

  @override
  int requestFrame(void Function(Duration timestamp) callback) =>
      SchedulerBinding.instance.scheduleFrameCallback(callback);

  @override
  void cancelFrame(int id) =>
      SchedulerBinding.instance.cancelFrameCallbackWithId(id);
}

/// Owns one outstanding frame request for any number of scalar motions.
/// Explicit suspension freezes time; resuming starts a fresh frame baseline.
class FMMotionScheduler {
  FMMotionScheduler({
    required FMMotionFrameSource frameSource,
    this.onFrame,
    FMMotionPolicy policy = FMMotionPolicy.standard,
  }) : _source = frameSource, _policy = policy;

  final FMMotionFrameSource _source;
  final void Function()? onFrame;
  FMMotionPolicy _policy;
  FMMotionPolicy get policy => _policy;

  /// Apply policy at the latest sampled frame. Reduced motion completes even
  /// paused motions, clears their frame requests and never replays them.
  void setPolicy(FMMotionPolicy value) {
    _ensureAlive();
    _policy = value;
    if (value.reducedMotion) {
      for (final motion in _motions) {
        motion._controller.completeImmediately();
        motion._resetFrame();
      }
    }
    _reconcile();
  }
  final Set<FMScheduledMotion> _motions = {};
  int? _pendingFrame;
  bool _dispatching = false;
  bool _suspended = false;
  bool _disposed = false;

  bool get isSuspended => _suspended;
  bool get isDisposed => _disposed;
  bool get hasPendingFrame => _pendingFrame != null;

  FMScheduledMotion createMotion({double initialValue = 0}) {
    _ensureAlive();
    final motion = FMScheduledMotion._(
      this,
      FMMotionController(initialValue: initialValue),
    );
    _motions.add(motion);
    return motion;
  }

  void suspend() {
    _ensureAlive();
    if (_suspended) return;
    _suspended = true;
    for (final motion in _motions) {
      motion._resetFrame();
    }
    _reconcile();
  }

  void resume() {
    _ensureAlive();
    if (!_suspended) return;
    _suspended = false;
    _reconcile();
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _cancelPendingFrame();
    for (final motion in _motions) {
      motion._resetFrame();
      motion._controller.cancel();
    }
    _motions.clear();
  }

  void _ensureAlive() {
    if (_disposed) throw StateError('Motion scheduler is disposed');
  }

  void _cancelPendingFrame() {
    final id = _pendingFrame;
    _pendingFrame = null;
    if (id != null) _source.cancelFrame(id);
  }

  void _reconcile() {
    if (_dispatching) return;
    final active = !_disposed &&
        !_suspended &&
        _motions.any((motion) => motion._controller.needsFrame);
    if (!active) {
      _cancelPendingFrame();
    } else {
      _pendingFrame ??= _source.requestFrame(_tick);
    }
  }

  void _tick(Duration timestamp) {
    _pendingFrame = null;
    if (_disposed || _suspended) return;
    _dispatching = true;
    var changed = false;
    try {
      for (final motion in _motions.toList(growable: false)) {
        if (!motion._controller.needsFrame) {
          motion._resetFrame();
          continue;
        }
        final previous = motion._lastFrame;
        motion._lastFrame = timestamp;
        // First frame (or a source-clock reset) establishes a new baseline.
        if (previous == null || timestamp <= previous) {
          if (previous != null && timestamp < previous) motion._fractionalMicros = 0;
          continue;
        }
        final scaled = (timestamp - previous).inMicroseconds *
            _policy.speed + motion._fractionalMicros;
        final micros = scaled.floor();
        motion._fractionalMicros = scaled - micros;
        if (micros == 0) continue;
        motion._controller.advance(Duration(microseconds: micros));
        if (!motion._controller.needsFrame) motion._resetFrame();
        changed = true;
      }
      if (changed) onFrame?.call();
    } finally {
      _dispatching = false;
      _reconcile();
    }
  }
}

/// Scheduler-owned motion. Use these commands rather than stepping manually.
/// A running retarget uses the last sampled frame as its time origin.
class FMScheduledMotion {
  FMScheduledMotion._(this._scheduler, this._controller);

  final FMMotionScheduler _scheduler;
  final FMMotionController _controller;
  Duration? _lastFrame;
  double _fractionalMicros = 0;
  void _resetFrame() {
    _lastFrame = null;
    _fractionalMicros = 0;
  }

  FMMotionSample get sample => _controller.sample;
  Duration get elapsed => _controller.elapsed;
  FMMotionStatus get status => _controller.status;
  bool get isAttached => _scheduler._motions.contains(this);

  void springTo(double target, FMMotionPhysics physics) =>
      _command(() => _controller.springTo(target, physics));

  void curveTo(double target, Duration duration) =>
      _command(() => _controller.curveTo(target, duration));

  void pause() => _command(_controller.pause);
  void resume() => _command(_controller.resume);
  void cancel() => _command(_controller.cancel);
  void snapTo(double value) => _command(() => _controller.snapTo(value));

  void detach() {
    if (!_scheduler._motions.remove(this)) return;
    _resetFrame();
    _controller.cancel();
    _scheduler._reconcile();
  }

  void _command(void Function() action) {
    if (!isAttached) throw StateError('Motion is detached');
    final wasRunning = _controller.needsFrame;
    action();
    if (_scheduler.policy.reducedMotion) _controller.completeImmediately();
    if (!wasRunning || !_controller.needsFrame) _resetFrame();
    _scheduler._reconcile();
  }
}
