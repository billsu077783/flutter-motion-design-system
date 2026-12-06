import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:fmds/fmds.dart';
import 'package:fmds_render_lab/main.dart';
import 'package:fmds_render_lab/preview/button_preview.dart';

/// Actual application on the platform engine. Wait for asynchronous shader,
/// image and capture readiness, not merely the end of route animations.
void main() {
  final binding=IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy=LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  testWidgets('Glass platform smoke on real engine', (tester) async {
    final entry=find.byKey(const ValueKey('catalog-Button'));
    final page=find.byType(FMButtonPreview);
    final press=find.text('Press me');
    final layout=find.byKey(const ValueKey('glass-live-layout'));
    final resourceError=find.byKey(const ValueKey('glass-resource-error'),skipOffstage:false);
    Future<void> waitFor(bool Function() ready,String step) async {
      debugPrint('GLASS SMOKE: waiting for $step');
      final clock=Stopwatch()..start();
      while(clock.elapsed<const Duration(seconds:45)){
        expect(tester.takeException(),isNull,reason:step);
        if(page.evaluate().isNotEmpty&&resourceError.evaluate().isNotEmpty){
          fail('Glass resource failure during $step: ${tester.widget<Text>(resourceError).data}');
        }
        if(ready())return;
        // Allow engine futures (FragmentProgram, Picture.toImage, GPU
        // raster and backdrop capture) to complete on the real event loop.
        // Pump alone must not stand in for elapsed wall time.
        await tester.runAsync(() async {
          await Future<void>.delayed(const Duration(milliseconds:100));
        });
        await tester.pump();
      }
      final texts=page.evaluate().isEmpty?<String>[]:
        tester.widgetList<Text>(find.descendant(of:page,matching:find.byType(Text)))
          .map((w)=>w.data??'').where((v)=>v.isNotEmpty).take(25).toList();
      fail('Timed out waiting for $step; layout count=${layout.evaluate().length}; page texts=$texts');
    }
    Future<void> settle() async {
      await tester.pumpAndSettle(const Duration(milliseconds:50));
      expect(tester.takeException(),isNull);
    }
    Future<void> reveal(Finder target) async {
      // Each page uses a single lazy ListView. Search from the top if a
      // target has been unmounted, rather than guessing scroll direction.
      if(target.evaluate().isEmpty){
        final scroll=find.byType(Scrollable).first;
        await waitFor(()=>scroll.evaluate().isNotEmpty,'scrollable for $target');
        tester.state<ScrollableState>(scroll).position.jumpTo(0);
        await tester.pump();
        for(var i=0;i<45&&target.evaluate().isEmpty;i++){
          final position=tester.state<ScrollableState>(scroll).position;
          final next=(position.pixels+140).clamp(0.0,position.maxScrollExtent).toDouble();
          position.jumpTo(next);
          await tester.pump(const Duration(milliseconds:100));
        }
      }
      expect(target,findsOneWidget,reason:'visible target $target');
      await tester.ensureVisible(target);
      await settle();
    }
    Future<void> tap(Finder target) async {
      await reveal(target);
      expect(target.hitTestable(),findsOneWidget);
      debugPrint('GLASS SMOKE: tap $target');
      await tester.tap(target);
      await settle();
    }
    Finder control(String label)=>find.widgetWithText(OutlinedButton,label);
    bool enabled(Finder finder)=>finder.evaluate().length==1&&tester.widget<OutlinedButton>(finder).onPressed!=null;
    Future<void> ready(String step) async {
      // The live surface is the first card of a lazy scrollable. Bring it
      // into the viewport before waiting for its LayoutBuilder.
      final scroll=find.descendant(of:page,matching:find.byType(Scrollable)).first;
      await waitFor(()=>scroll.evaluate().isNotEmpty,'Button page scrollable');
      tester.state<ScrollableState>(scroll).position.jumpTo(0);
      await tester.pump();
      await waitFor(()=>layout.evaluate().length==1,step);
      await reveal(press);
    }
    Future<FMGlassRenderer> renderer() async {
      await ready('shader-backed component');
      final runtime=tester.widget<FMGlassButtonLayout>(layout).runtime;
      late FMGlassRenderer result;
      runtime.configure((r){result=r as FMGlassRenderer;});
      await settle();
      return result;
    }
    Future<void> waitControl(String label) async {
      final finder=control(label);
      await reveal(finder);
      await waitFor(()=>enabled(finder), 'enabled $label');
    }
    Future<void> open() async {
      await tap(entry);
      await waitFor(()=>page.evaluate().length==1,'Button route');
      await ready('initial async texture creation');
      await waitControl('Light');
    }

    await tester.pumpWidget(const FMDSApp());
    await settle();
    await open();
    expect((await renderer()).usingFallback,isFalse,
      reason:'High quality requires actual shader and textures');
    // Stop automatic capture after initial readiness, then explicitly capture
    // each new geometry. This isolates the smoke test from coalesced timers.
    await tap(control('Auto backdrop on'));
    await waitControl('Light');
    await tap(press);
    await reveal(find.text('ACTIVATIONS / 1'));

    for(final geometry in ['Square','Tall','Wide','Baseline']){
      await waitControl(geometry);
      await tap(control(geometry));
      await waitControl('Light');
      await tap(control('Light'));
      // Label changes only after theme texture publication; do not scroll
      // for a control that has not yet been created.
      await waitFor(()=>enabled(control('Dark')),'dark theme published / $geometry');
      await tap(control('Dark'));
      await waitFor(()=>enabled(control('Light')),'light theme restored / $geometry');
      expect((await renderer()).usingFallback,isFalse,reason:geometry);
    }

    final capture=control('Capture backdrop');
    final refresh=control('Refresh backdrop');
    // A previously completed automatic capture may already have changed
    // the label. Both controls must use the real capture path.
    await reveal(find.byWidgetPredicate((w)=>w is OutlinedButton&&
      w.child is Text&&['Capture backdrop','Refresh backdrop'].contains((w.child as Text).data)));
    final captureControl=capture.evaluate().isNotEmpty?capture:refresh;
    await waitFor(()=>enabled(captureControl),'capture available');
    await tap(captureControl);
    await waitFor(()=>enabled(refresh),'captured texture published');
    expect((await renderer()).usingFallback,isFalse);

    await tap(find.text('medium'));
    expect((await renderer()).requestedQuality,FMQuality.medium);
    await tap(find.text('low'));
    expect((await renderer()).fallbackReason,'low quality');
    await tap(find.text('high'));
    expect((await renderer()).usingFallback,isFalse);
    await tap(control('Enabled'));
    await tap(press);
    await reveal(find.text('ACTIVATIONS / 1'));
    await tap(control('Disabled'));
    await tap(press);
    await reveal(find.text('ACTIVATIONS / 2'));
    await tap(control('< INDEX'));
    expect(find.byType(FMDSIndex),findsOneWidget);
    await open();
    expect((await renderer()).usingFallback,isFalse);
    await tap(control('< INDEX'));
    await settle();
  });
}
