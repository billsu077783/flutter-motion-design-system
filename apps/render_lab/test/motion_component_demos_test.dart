import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fmds/fmds.dart';
import 'package:fmds_render_lab/preview/motion_component_demos.dart';
import 'package:fmds_render_lab/preview/motion_elastic_position.dart';

class _Harness extends StatefulWidget {
  const _Harness({this.spring=false});
  final bool spring;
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
    child:FMMotionComponentDemos(scheduler:scheduler,spring:widget.spring,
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
  test('elastic projection is identity inside, monotonic beyond endpoints',(){
    expect(fmMotionElasticPosition(.5,0,1,.2),.5);
    expect(fmMotionElasticPosition(0,0,1,.2),0);
    expect(fmMotionElasticPosition(1,0,1,.2),1);
    final a=fmMotionElasticPosition(1.05,0,1,.2);
    final b=fmMotionElasticPosition(1.10,0,1,.2);
    expect(a,greaterThan(1));
    expect(b,greaterThan(a));
    expect(b,lessThan(1.2));
    expect(fmMotionElasticPosition(-.1,0,1,.2),lessThan(0));
    expect(fmMotionElasticPosition(-.2,0,1,.2),greaterThan(-.2));
  });

  testWidgets('short tap visibly compresses and springs back',(tester) async {
    await tester.binding.setSurfaceSize(const Size(420,1200));
    addTearDown(()=>tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const _Harness(spring:true));
    final button=find.byKey(const ValueKey('demo-press'));
    final transform=find.byKey(const ValueKey('demo-press-scale'));
    double scale()=>tester.widget<Transform>(transform).transform.storage[0];
    expect(scale(),closeTo(1,.001));
    await tester.tap(button);
    await tester.pump();
    var smallest=1.0,largest=1.0;
    for(var i=0;i<65;i++){
      await tester.pump(const Duration(milliseconds:16));
      final current=scale();
      if(current<smallest)smallest=current;
      if(current>largest)largest=current;
    }
    expect(smallest,lessThan(.96));
    expect(largest,greaterThan(1.005));
    await tester.pumpAndSettle();
    expect(scale(),closeTo(1,.001));
    expect(find.text('Press me · 1'),findsOneWidget);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('segment moves beyond endpoint and returns without a plateau',(tester) async {
    await tester.binding.setSurfaceSize(const Size(420,1200));
    addTearDown(()=>tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const _Harness(spring:true));
    final indicator=find.byKey(const ValueKey('demo-indicator'));
    await tester.tap(find.byKey(const ValueKey('demo-tab-2')));
    await tester.pump();
    final positions=<double>[];
    for(var i=0;i<65;i++){
      await tester.pump(const Duration(milliseconds:16));
      positions.add(tester.getTopLeft(indicator).dx);
    }
    await tester.pumpAndSettle();
    final target=tester.getTopLeft(indicator).dx;
    final overshoot=positions.where((p)=>p>target+.1).toList();
    expect(overshoot.length,greaterThan(2));
    expect(overshoot.toSet().length,greaterThan(2));
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox());
  });

}
