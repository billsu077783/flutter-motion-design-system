import 'package:fmds/fmds.dart';
import 'package:flutter_test/flutter_test.dart';

class _Frames implements FMMotionFrameSource {
  final callbacks = <int, void Function(Duration)>{};
  int serial = 0;
  @override
  int requestFrame(void Function(Duration) callback) {
    callbacks[++serial] = callback;
    return serial;
  }
  @override
  void cancelFrame(int id) { callbacks.remove(id); }
  void pump(int micros) {
    final callback = callbacks.remove(callbacks.keys.single)!;
    callback(Duration(microseconds: micros));
  }
}

void main() {
  const duration = Duration(milliseconds: 100);
  final physics = FMMotionPhysics(mass: 1, stiffness: 100, damping: 12);

  test('policy bounds and platform preference precedence', () {
    expect(() => FMMotionPolicy(speed: 0), throwsArgumentError);
    expect(() => FMMotionPolicy(speed: double.infinity), throwsArgumentError);
    expect(() => FMMotionPolicy(intensity: double.nan), throwsArgumentError);
    expect(() => FMMotionPolicy(intensity: 1.1), throwsArgumentError);
    final local = FMMotionPolicy(speed: 2, intensity: .5);
    expect(local.decorativeOffset(-10), -5);
    expect(local.withPlatformPreference(disableAnimations: true).decorativeOffset(10), 0);
    expect(FMMotionPolicy(reducedMotion: true)
        .withPlatformPreference(disableAnimations: false).reducedMotion, isTrue);
    expect(() => local.decorativeOffset(double.nan), throwsArgumentError);
  });

  test('speed change preserves trajectory position and signed velocity', () {
    final frames = _Frames();
    final scheduler = FMMotionScheduler(frameSource: frames);
    addTearDown(scheduler.dispose);
    final motion = scheduler.createMotion()..curveTo(1, duration);
    frames.pump(0);
    frames.pump(25000);
    final before = motion.sample;
    scheduler.setPolicy(FMMotionPolicy(speed: 2, intensity: .2));
    expect(motion.sample, same(before));
    expect(frames.callbacks.length, 1);
    frames.pump(50000);
    expect(motion.elapsed, const Duration(milliseconds: 75));
    frames.pump(62500);
    expect(motion.sample.value, 1);
    expect(motion.status, FMMotionStatus.completed);
    expect(frames.callbacks, isEmpty);
  });

  test('fractional speed keeps elapsed time across small frames', () {
    final frames = _Frames();
    final scheduler = FMMotionScheduler(frameSource: frames, policy: FMMotionPolicy(speed: .5));
    addTearDown(scheduler.dispose);
    final motion = scheduler.createMotion()..curveTo(1, duration);
    frames.pump(0);
    frames.pump(1);
    expect(motion.elapsed, Duration.zero);
    frames.pump(2);
    expect(motion.elapsed, const Duration(microseconds: 1));
    frames.pump(3);
    frames.pump(4);
    expect(motion.elapsed, const Duration(microseconds: 2));
  });

  test('reduced motion settles running and paused motions without replay', () {
    final frames = _Frames();
    final scheduler = FMMotionScheduler(frameSource: frames);
    addTearDown(scheduler.dispose);
    final a = scheduler.createMotion()..springTo(2, physics);
    final b = scheduler.createMotion()..curveTo(-3, duration)..pause();
    final idle = scheduler.createMotion(initialValue: 7);
    frames.pump(0);
    frames.pump(25000);
    scheduler.setPolicy(FMMotionPolicy(reducedMotion: true));
    expect(a.sample.value, 2);
    expect(b.sample.value, -3);
    expect(a.sample.velocity, 0);
    expect(b.sample.velocity, 0);
    expect(a.status, FMMotionStatus.completed);
    expect(b.status, FMMotionStatus.completed);
    expect(idle.status, FMMotionStatus.idle);
    expect(idle.sample.value, 7);
    expect(frames.callbacks, isEmpty);
    scheduler.setPolicy(FMMotionPolicy.standard);
    expect(frames.callbacks, isEmpty);
    a.curveTo(4, duration);
    expect(frames.callbacks.length, 1);
  });

  test('new reduced motion commands complete and invalid requests do not mutate', () {
    final frames = _Frames();
    final scheduler = FMMotionScheduler(frameSource: frames,
      policy: FMMotionPolicy(reducedMotion: true, intensity: 0));
    addTearDown(scheduler.dispose);
    final a = scheduler.createMotion()..curveTo(4, duration);
    expect(a.sample.value, 4);
    expect(a.status, FMMotionStatus.completed);
    expect(() => a.curveTo(5, Duration.zero), throwsArgumentError);
    expect(a.sample.value, 4);
    a.springTo(-1, physics);
    expect(a.sample.value, -1);
    expect(a.sample.velocity, 0);
    expect(a.status, FMMotionStatus.completed);
    expect(frames.callbacks, isEmpty);
  });

  test('policy works while suspended and after disposal', () {
    final frames = _Frames();
    final scheduler = FMMotionScheduler(frameSource: frames);
    final a = scheduler.createMotion()..curveTo(5, duration);
    scheduler.suspend();
    scheduler.setPolicy(FMMotionPolicy(reducedMotion: true));
    expect(a.sample.value, 5);
    scheduler.resume();
    expect(frames.callbacks, isEmpty);
    scheduler.dispose();
    expect(() => scheduler.setPolicy(FMMotionPolicy.standard), throwsStateError);
  });
}
