import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:fmds_render_lab/fmds/backdrop_refresh.dart';

void main() {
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
