import 'package:fmds/fmds.dart';
import 'package:flutter_test/flutter_test.dart';

class _FrameSource implements FMMotionFrameSource {
  final callbacks = <int, void Function(Duration)>{};
  int nextId = 0;

  @override
  int requestFrame(void Function(Duration) callback) {
    final id = ++nextId;
    callbacks[id] = callback;
    return id;
  }

  @override
  void cancelFrame(int id) => callbacks.remove(id);

  void pump(int milliseconds) {
    expect(callbacks.length, 1);
    final id = callbacks.keys.single;
    final callback = callbacks.remove(id)!;
    callback(Duration(milliseconds: milliseconds));
  }
}

void main() {
  const duration = Duration(milliseconds: 100);
  late _FrameSource source;
  late FMMotionScheduler scheduler;

  setUp(() {
    source = _FrameSource();
    scheduler = FMMotionScheduler(frameSource: source);
  });

  tearDown(() => scheduler.dispose());

  test('one outstanding frame; late start has independent origin', () {
    final a = scheduler.createMotion()..curveTo(1, duration);
    expect(source.callbacks.length, 1);
    source.pump(0);
    final b = scheduler.createMotion()..curveTo(2, duration);
    expect(source.callbacks.length, 1);
    source.pump(50);
    expect(a.sample.value, closeTo(.5, 1e-12));
    expect(b.sample.value, 0);
    source.pump(100);
    expect(a.status, FMMotionStatus.completed);
    expect(b.sample.value, closeTo(1, 1e-12));
    source.pump(150);
    expect(b.sample.value, 2);
    expect(scheduler.hasPendingFrame, isFalse);
    expect(source.callbacks, isEmpty);
  });

  test('pause and resume do not count inactive time', () {
    final a = scheduler.createMotion()..curveTo(1, duration);
    source.pump(10);
    source.pump(40);
    final before = a.sample;
    a.pause();
    expect(source.callbacks, isEmpty);
    a.resume();
    source.pump(1000);
    expect(a.sample, same(before));
    source.pump(1070);
    expect(a.status, FMMotionStatus.completed);
    expect(a.sample.value, 1);
  });

  test('suspend freezes all motion; repeated calls are idempotent', () {
    final a = scheduler.createMotion()..curveTo(1, duration);
    source.pump(0);
    source.pump(25);
    final before = a.sample;
    scheduler.suspend();
    scheduler.suspend();
    final b = scheduler.createMotion()..curveTo(2, duration);
    expect(source.callbacks, isEmpty);
    scheduler.resume();
    scheduler.resume();
    expect(source.callbacks.length, 1);
    source.pump(5000);
    expect(a.sample, same(before));
    expect(b.sample.value, 0);
    source.pump(5075);
    expect(a.status, FMMotionStatus.completed);
    expect(b.status, FMMotionStatus.running);
    b.snapTo(3);
    expect(source.callbacks, isEmpty);
  });

  test('retarget keeps sampled velocity and avoids an extra idle frame', () {
    final a = scheduler.createMotion()..curveTo(1, duration);
    source.pump(0);
    source.pump(25);
    final before = a.sample;
    a.curveTo(-1, duration);
    expect(a.sample, same(before));
    source.pump(50);
    expect(a.elapsed, const Duration(milliseconds: 25));
    a.cancel();
    expect(a.sample.velocity, 0);
    expect(source.callbacks, isEmpty);
  });

  test('backward and repeated timestamps cannot advance negative time', () {
    final a = scheduler.createMotion()..curveTo(1, duration);
    source.pump(100);
    source.pump(125);
    final before = a.sample;
    source.pump(125);
    source.pump(10);
    expect(a.sample, same(before));
    source.pump(35);
    expect(a.elapsed, const Duration(milliseconds: 50));
  });

  test('invalid requests, detach and disposal clean up scheduling', () {
    final a = scheduler.createMotion();
    expect(() => a.curveTo(1, Duration.zero), throwsArgumentError);
    expect(source.callbacks, isEmpty);
    a.curveTo(1, duration);
    a.detach();
    a.detach();
    expect(a.isAttached, isFalse);
    expect(source.callbacks, isEmpty);
    expect(() => a.resume(), throwsStateError);
    final b = scheduler.createMotion()..curveTo(2, duration);
    scheduler.dispose();
    expect(b.isAttached, isFalse);
    expect(b.status, FMMotionStatus.cancelled);
    expect(b.sample.velocity, 0);
    expect(source.callbacks, isEmpty);
    expect(() => scheduler.createMotion(), throwsStateError);
    expect(() => b.snapTo(0), throwsStateError);
  });

  test('frame callback can safely start another motion', () {
    scheduler.dispose();
    var calls = 0;
    late FMScheduledMotion b;
    scheduler = FMMotionScheduler(
      frameSource: source,
      onFrame: () {
        calls++;
        if (calls == 1) b.curveTo(2, duration);
      },
    );
    final a = scheduler.createMotion()..curveTo(1, duration);
    b = scheduler.createMotion();
    source.pump(0);
    source.pump(100);
    expect(a.status, FMMotionStatus.completed);
    expect(source.callbacks.length, 1);
    source.pump(200);
    expect(b.sample.value, 0);
    source.pump(300);
    expect(b.sample.value, 2);
    expect(calls, 2);
    expect(source.callbacks, isEmpty);
  });

  testWidgets('Flutter adapter advances on transient callbacks',
      (tester) async {
    final flutterScheduler = FMMotionScheduler(
      frameSource: const FMFlutterMotionFrameSource(),
    );
    addTearDown(flutterScheduler.dispose);
    final a = flutterScheduler.createMotion()..curveTo(1, duration);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(a.sample.value, closeTo(.5, 1e-12));
    await tester.pump(const Duration(milliseconds: 50));
    expect(a.status, FMMotionStatus.completed);
    expect(flutterScheduler.hasPendingFrame, isFalse);
  });
  test('disposing scheduler inside frame callback cancels all motions', () {
    scheduler.dispose();
    scheduler = FMMotionScheduler(frameSource: source,
      onFrame: () => scheduler.dispose());
    final a = scheduler.createMotion()..curveTo(1, duration);
    final b = scheduler.createMotion()..curveTo(2, duration);
    source.pump(0);
    source.pump(25);
    expect(scheduler.isDisposed,isTrue);
    expect(a.isAttached,isFalse);
    expect(b.isAttached,isFalse);
    expect(a.status,FMMotionStatus.cancelled);
    expect(b.status,FMMotionStatus.cancelled);
    expect(source.callbacks,isEmpty);
  });

  test('detaching one motion during callback preserves the other timeline', () {
    scheduler.dispose();
    late FMScheduledMotion a;
    var calls=0;
    scheduler=FMMotionScheduler(frameSource:source,onFrame:(){
      if(++calls==1)a.detach();
    });
    a=scheduler.createMotion()..curveTo(1,duration);
    final b=scheduler.createMotion()..curveTo(2,duration);
    source.pump(0);
    source.pump(25);
    expect(a.isAttached,isFalse);
    expect(b.elapsed,const Duration(milliseconds:25));
    expect(source.callbacks.length,1);
    source.pump(100);
    expect(b.sample.value,2);
    expect(b.status,FMMotionStatus.completed);
    expect(source.callbacks,isEmpty);
  });

}
