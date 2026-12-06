import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fmds/fmds.dart';
import 'package:fmds_render_lab/preview/motion_component_demos.dart';

class _Harness extends StatefulWidget {
  const _Harness();
  @override
  State<_Harness> createState()=>_HarnessState();
}
class _HarnessState extends State<_Harness> {
  late final FMMotionScheduler scheduler;
  @override
  void initState(){
    super.initState();
    scheduler=FMMotionScheduler(frameSource:const FMFlutterMotionFrameSource(),
      onFrame:(){if(mounted)setState((){});});
  }
  @override
  void dispose(){scheduler.dispose();super.dispose();}
  @override
  Widget build(BuildContext context)=>MaterialApp(home:Scaffold(body:SingleChildScrollView(
    child:FMMotionComponentDemos(scheduler:scheduler,spring:false,
      physics:FMMotionPhysics(mass:1,stiffness:180,damping:12),
      onChanged:()=>setState((){})),
  )));
}
void main(){
  testWidgets('toggle and segment retarget real rendered components',(tester) async {
    await tester.binding.setSurfaceSize(const Size(420,1200));
    addTearDown(()=>tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const _Harness());
    final toggle=find.byKey(const ValueKey('demo-toggle'));
    final thumb=find.byKey(const ValueKey('demo-thumb'));
    final start=tester.getTopLeft(thumb).dx;
    await tester.tap(toggle);
    await tester.pump();
    await tester.pump(const Duration(milliseconds:120));
    final mid=tester.getTopLeft(thumb).dx;
    expect(mid,greaterThan(start));
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(thumb).dx,closeTo(start,.01));
    final indicator=find.byKey(const ValueKey('demo-indicator'));
    final left=tester.getTopLeft(indicator).dx;
    await tester.tap(find.byKey(const ValueKey('demo-tab-2')));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(indicator).dx,greaterThan(left+100));
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
