import 'package:flutter/scheduler.dart';

import 'motion_contract.dart';
import 'motion_controller.dart';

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
  }) : _source = frameSource;

  final FMMotionFrameSource _source;
  final void Function()? onFrame;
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
      motion._lastFrame = null;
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
      motion._lastFrame = null;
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
          motion._lastFrame = null;
          continue;
        }
        final previous = motion._lastFrame;
        motion._lastFrame = timestamp;
        // First frame (or a source-clock reset) establishes a new baseline.
        if (previous == null || timestamp <= previous) continue;
        motion._controller.advance(timestamp - previous);
        if (!motion._controller.needsFrame) motion._lastFrame = null;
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
    _lastFrame = null;
    _controller.cancel();
    _scheduler._reconcile();
  }

  void _command(void Function() action) {
    if (!isAttached) throw StateError('Motion is detached');
    final wasRunning = _controller.needsFrame;
    action();
    if (!wasRunning || !_controller.needsFrame) _lastFrame = null;
    _scheduler._reconcile();
  }
}
