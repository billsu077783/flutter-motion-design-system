import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:fmds/fmds.dart';

void main() {
  testWidgets('dispose before scheduled frame prevents capture', (tester) async {
    var calls = 0;
    final refresh = FMBackdropRefresh(() async { calls++; });
    refresh.invalidate();
    refresh.dispose();
    await tester.pump();
    expect(calls, 0);
  });
  testWidgets('dispose during capture prevents queued refresh', (tester) async {
    var calls = 0;
    final pending = Completer<void>();
    final refresh = FMBackdropRefresh(() async {
      calls++;
      await pending.future;
    });
    refresh.invalidate();
    await tester.pump();
    refresh.invalidate();
    refresh.dispose();
    pending.complete();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(calls, 1);
  });
  testWidgets('coalesces invalidations and never overlaps captures', (tester) async {
    var calls = 0;
    final pending = Completer<void>();
    final refresh = FMBackdropRefresh(() async {
      calls++;
      if (calls == 1) await pending.future;
    });
    refresh.invalidate();
    refresh.invalidate();
    await tester.pump();
    expect(calls, 1);
    refresh.invalidate();
    await tester.pump();
    expect(calls, 1);
    pending.complete();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 110));
    await tester.pump();
    expect(calls, 2);
    refresh.dispose();
    refresh.invalidate();
    await tester.pump(const Duration(seconds: 1));
    expect(calls, 2);
  });
}
