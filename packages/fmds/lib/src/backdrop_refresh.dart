import 'dart:async';
import 'package:flutter/scheduler.dart';

/// Coalesces background invalidations, captures after paint, and never overlaps
/// captures. Hosts notify only when background content or geometry changes.
class FMBackdropRefresh {
  FMBackdropRefresh(this.capture, {this.minimumInterval = const Duration(milliseconds: 100)});
  final Future<void> Function() capture;
  final Duration minimumInterval;
  bool _dirty = false, _busy = false, _scheduled = false, _disposed = false;
  Timer? _timer;

  void invalidate() {
    if (_disposed) return;
    _dirty = true;
    _schedule();
  }

  void _schedule() {
    if (_disposed || _busy || _scheduled || _timer != null || !_dirty) return;
    _scheduled = true;
    SchedulerBinding.instance.addPostFrameCallback((_) async {
      _scheduled = false;
      if (_disposed || !_dirty) return;
      _dirty = false;
      _busy = true;
      try {
        await capture();
      } finally {
        _busy = false;
        if (!_disposed) {
          _timer = Timer(minimumInterval, () {
            _timer = null;
            _schedule();
          });
        }
      }
    });
    SchedulerBinding.instance.ensureVisualUpdate();
  }

  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _timer = null;
  }
}
