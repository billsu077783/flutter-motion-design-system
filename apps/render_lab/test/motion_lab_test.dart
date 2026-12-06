import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fmds_render_lab/main.dart';
import 'package:fmds_render_lab/preview/motion_lab.dart';

void main(){
  testWidgets('Motion Lab catalog navigation and material-independent controls',(tester) async {
    await tester.binding.setSurfaceSize(const Size(900,1200));
    addTearDown(()=>tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const FMDSApp());
    await tester.pumpAndSettle();
    final entry=find.byKey(const ValueKey('catalog-Motion Lab'));
    await tester.scrollUntilVisible(entry,200);
    await tester.ensureVisible(entry);
    await tester.pumpAndSettle();
    await tester.tap(entry);
    await tester.pumpAndSettle();
    expect(find.byType(FMMotionLab),findsOneWidget);
    await tester.pumpWidget(const MaterialApp(home:FMMotionLab(initialDiagnostics:true)));
    await tester.pumpAndSettle();
    expect(find.textContaining('Track 1 / idle'),findsOneWidget);
    await tester.tap(find.text('Curve'));
    await tester.pump();
    await tester.tap(find.text('Run all'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds:100));
    expect(find.textContaining('Track 1 / running'),findsOneWidget);
    expect(find.textContaining('Track 3 / running'),findsOneWidget);
    await tester.tap(find.text('Pause'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Track 1 / paused'),findsOneWidget);
    await tester.tap(find.text('Resume'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Track 1 / completed'),findsOneWidget);
    await tester.tap(find.text('Reset'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Track 1 / idle'),findsOneWidget);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    expect(tester.takeException(),isNull);
  });
  testWidgets('platform reduced motion settles new requests immediately',(tester) async {
    await tester.binding.setSurfaceSize(const Size(900,1200));
    addTearDown(()=>tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(home:MediaQuery(
      data:const MediaQueryData(disableAnimations:true,size:Size(900,1200)),
      child:const FMMotionLab(initialDiagnostics:true))));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Run all'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Track 1 / completed'),findsOneWidget);
    expect(find.textContaining('Track 3 / completed'),findsOneWidget);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
