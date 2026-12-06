import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:fmds/fmds.dart';
import 'preview_shell.dart';
import 'motion_component_demos.dart';
import 'motion_elastic_position.dart';

class FMMotionLab extends StatefulWidget {
  const FMMotionLab({super.key,this.initialDiagnostics=false});
  final bool initialDiagnostics;
  @override
  State<FMMotionLab> createState()=>_FMMotionLabState();
}

class _FMMotionLabState extends State<FMMotionLab> with WidgetsBindingObserver {
  late final FMMotionScheduler scheduler;
  late final List<FMScheduledMotion> tracks;
  final history=<double>[];
  late bool diagnostics=widget.initialDiagnostics;
  final velocityHistory=<double>[];
  bool spring=true, reduced=false, platformReduced=false, forward=true;
  double speed=1,intensity=1,stiffness=180,damping=12;
  double? frameMs,buildMs,rasterMs;
  Duration? previousFrame;
  int sampledFrames=0;
  static const colors=[Color(0xff78e4d0),Color(0xff83a9ef),Color(0xffe2b975)];
  @override
  void initState(){
    super.initState();
    scheduler=FMMotionScheduler(frameSource:const FMFlutterMotionFrameSource(),
      onFrame:recordFrame);
    tracks=List.generate(3,(_)=>scheduler.createMotion());
    WidgetsBinding.instance.addObserver(this);
    SchedulerBinding.instance.addTimingsCallback(timings);
  }
  @override
  void didChangeDependencies(){
    super.didChangeDependencies();
    platformReduced=MediaQuery.disableAnimationsOf(context);
    applyPolicy();
  }
  @override
  void didChangeAppLifecycleState(AppLifecycleState state){
    previousFrame=null;
    if(state==AppLifecycleState.resumed){
      scheduler.resume();
    } else {
      scheduler.suspend();
    }
  }
  void applyPolicy(){
    scheduler.setPolicy(FMMotionPolicy(speed:speed,intensity:intensity,reducedMotion:reduced)
      .withPlatformPreference(disableAnimations:platformReduced));
  }
  void recordFrame(){
    if(!mounted)return;
    final now=SchedulerBinding.instance.currentFrameTimeStamp;
    setState((){
      final prev=previousFrame;
      if(prev!=null&&now>prev){frameMs=(now-prev).inMicroseconds/1000;}
      previousFrame=tracks.any((m)=>m.status==FMMotionStatus.running)?now:null;
      sampledFrames++;
      recordSample();
    });
  }
  void recordSample(){
    history.add(tracks.first.sample.value);
    velocityHistory.add(tracks.first.sample.velocity);
    if(history.length>120){history.removeAt(0);velocityHistory.removeAt(0);}
  }
  void timings(List<ui.FrameTiming> values){
    if(!mounted||values.isEmpty||!tracks.any((m)=>m.status==FMMotionStatus.running))return;
    final last=values.last;
    // Do not schedule a new frame solely for timing telemetry; next animation
    // frame updates the UI. These are app-wide engine-reported durations.
    buildMs=last.buildDuration.inMicroseconds/1000;
    rasterMs=last.rasterDuration.inMicroseconds/1000;
  }
  @override
  void dispose(){
    SchedulerBinding.instance.removeTimingsCallback(timings);
    WidgetsBinding.instance.removeObserver(this);
    scheduler.dispose();
    super.dispose();
  }
  void target(double value,{bool all=false}){
    setState((){
      if(!tracks.any((m)=>m.status==FMMotionStatus.running))previousFrame=null;
      final count=all?tracks.length:1;
      for(var i=0;i<count;i++){
        final motion=tracks[i];
        if(spring){
          motion.springTo(value,FMMotionPhysics(mass:1,
            stiffness:stiffness*(1+i*.35),damping:damping));
        }else{
          motion.curveTo(value,Duration(milliseconds:450+i*220));
        }
      }
      forward=value==0;
      recordSample();
    });
  }
  void command(void Function(FMScheduledMotion) action){
    setState((){
      for(final track in tracks){action(track);}
      if(!tracks.any((m)=>m.status==FMMotionStatus.running))previousFrame=null;
      recordSample();
    });
  }
  void reset(){
    setState((){
      for(final track in tracks){track.snapTo(0);}
      previousFrame=null;frameMs=null;buildMs=null;rasterMs=null;sampledFrames=0;
      history.clear();velocityHistory.clear();
      forward=true;
    });
  }
  Widget slider(String label,double value,double min,double max,ValueChanged<double> changed)=>
    Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text('$label / ${value.toStringAsFixed(2)}'),
      Slider(value:value,min:min,max:max,onChanged:changed),
    ]);
  String metric(double? value)=>value==null?'—':'${value.toStringAsFixed(1)} ms';
  Widget lane(FMScheduledMotion motion,int i){
    final p=motion.sample.value;
    final decorative=scheduler.policy.decorativeOffset(5);
    return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text('Track ${i+1} / ${motion.status.name}  ·  x ${p.toStringAsFixed(3)}  ·  v ${motion.sample.velocity.toStringAsFixed(3)}'),
      SizedBox(height:42,child:LayoutBuilder(builder:(context,c){
        final width=c.maxWidth;
        final travel=(width-66).clamp(0.0,double.infinity).toDouble();
        return Stack(clipBehavior:Clip.hardEdge,children:[
          Positioned(left:33,right:33,top:20,child:Container(height:2,color:const Color(0xff344557))),
          Positioned(left:20+fmMotionElasticPosition(p*travel,0,travel,18),
            top:8,child:Transform.translate(offset:Offset(0,decorative*(1-(2*p-1).abs()).clamp(0.0,1.0)),
              child:Container(width:26,height:26,decoration:BoxDecoration(
                shape:BoxShape.circle,color:colors[i])))),
        ]);
      })),
    ]);
  }
  @override
  Widget build(BuildContext context)=>FMPreviewShell(
    section:'03 / VALIDATION LAB',title:'Motion Lab',
    subtitle:'D03-A06 / MATERIAL-INDEPENDENT MOTION',
    back:TextButton(onPressed:()=>Navigator.of(context).pop(),child:const Text('< INDEX')),
    children:[
      if(!widget.initialDiagnostics)...[
      const Text('LIVE COMPONENT INTERACTIONS',style:TextStyle(fontSize:16,fontWeight:FontWeight.bold)),
      const SizedBox(height:8),
      const Text('All five demos use the same FMDS scheduler and current motion policy. No Glass or Liquid engine required.'),
      const SizedBox(height:12),
      Wrap(spacing:8,runSpacing:8,children:[
        ChoiceChip(label:const Text('Demo spring'),selected:spring,onSelected:(_)=>setState(()=>spring=true)),
        ChoiceChip(label:const Text('Demo curve'),selected:!spring,onSelected:(_)=>setState(()=>spring=false)),
        FilterChip(label:const Text('Demo reduced motion'),selected:reduced,onSelected:(v)=>setState((){reduced=v;applyPolicy();})),
      ]),
      slider('Demo speed',speed,.1,4,(v)=>setState((){speed=v;applyPolicy();})),
      slider('Demo intensity',intensity,0,1,(v)=>setState((){intensity=v;applyPolicy();})),
      FMMotionComponentDemos(scheduler:scheduler,spring:spring,
        physics:FMMotionPhysics(mass:1,stiffness:stiffness,damping:damping),
        onChanged:(){if(mounted)setState((){});}),
      SwitchListTile(title:const Text('Engineering diagnostics'),value:diagnostics,
        onChanged:(v)=>setState(()=>diagnostics=v)),
      ],
      if(diagnostics)...[
      for(var i=0;i<tracks.length;i++)lane(tracks[i],i),
      const SizedBox(height:12),
      Wrap(spacing:8,runSpacing:8,children:[
        ChoiceChip(label:const Text('Spring'),selected:spring,onSelected:(_)=>setState(()=>spring=true)),
        ChoiceChip(label:const Text('Curve'),selected:!spring,onSelected:(_)=>setState(()=>spring=false)),
        OutlinedButton(onPressed:()=>target(forward?1:0),child:const Text('Retarget')),
        OutlinedButton(onPressed:()=>target(forward?1:0,all:true),child:const Text('Run all')),
        OutlinedButton(onPressed:()=>command((m)=>m.pause()),child:const Text('Pause')),
        OutlinedButton(onPressed:()=>command((m)=>m.resume()),child:const Text('Resume')),
        OutlinedButton(onPressed:()=>command((m)=>m.cancel()),child:const Text('Cancel')),
        OutlinedButton(onPressed:reset,child:const Text('Reset')),
      ]),
      const SizedBox(height:20),
      const Text('POSITION / VELOCITY TRACE'),
      SizedBox(height:124,child:CustomPaint(painter:_TracePainter(
        List.of(history),List.of(velocityHistory)))),
      const Text('Green: position (fixed scale). Blue: signed velocity (fixed scale ±12 units/s, clipped). Last 120 sampled frames.'),
      const SizedBox(height:16),
      const Text('POLICY'),
      slider('Speed',speed,.1,4,(v)=>setState((){speed=v;applyPolicy();recordSample();})),
      slider('Intensity (decorative offset)',intensity,0,1,(v)=>setState((){intensity=v;applyPolicy();})),
      SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('Reduced Motion'),
        value:reduced,onChanged:(v)=>setState((){reduced=v;applyPolicy();recordSample();})),
      Text('Platform disableAnimations: $platformReduced / Effective: ${scheduler.policy.reducedMotion}'),
      slider('Spring stiffness',stiffness,60,380,(v)=>setState(()=>stiffness=v)),
      slider('Spring damping',damping,4,70,(v)=>setState(()=>damping=v)),
      const Text('Spring coefficients apply on next retarget. Speed and reduced motion apply immediately.'),
      const SizedBox(height:20),
      const Text('FRAME TELEMETRY'),
      Text('Active tracks: ${tracks.where((m)=>m.status==FMMotionStatus.running).length} / Pending shared frame: ${scheduler.hasPendingFrame}'),
      Text('Sampled frames: $sampledFrames / Interval: ${metric(frameMs)}'),
      Text('Callback rate: ${frameMs!=null&&frameMs!>0?(1000/frameMs!).toStringAsFixed(1):"—"} Hz'),
      Text('Engine build: ${metric(buildMs)} / Raster: ${metric(rasterMs)}'),
      const Text('Callback interval is not GPU FPS. Engine timing is app-wide and may be unavailable on web/test. This lab is not a native performance certification.'),
      ],
    ]);
}

class _TracePainter extends CustomPainter {
  const _TracePainter(this.position,this.velocity);
  final List<double> position,velocity;
  @override
  void paint(Canvas canvas,Size size){
    canvas.drawRect(Offset.zero&size,Paint()..color=const Color(0xff101b26));
    for(final y in [.1,.5,.9]){
      canvas.drawLine(Offset(0,size.height*y),Offset(size.width,size.height*y),
        Paint()..color=const Color(0xff304252)..strokeWidth=.7);
    }
    void line(List<double> samples,Color color,double min,double max){
      if(samples.isEmpty)return;
      final path=Path();
      for(var i=0;i<samples.length;i++){
        final x=size.width*i/119;
        final y=size.height*(1-((samples[i]-min)/(max-min)).clamp(0.0,1.0));
        if(i==0){path.moveTo(x,y);}else{path.lineTo(x,y);}
      }
      canvas.drawPath(path,Paint()..color=color..style=PaintingStyle.stroke..strokeWidth=1.8);
    }
    line(position,const Color(0xff78e4d0),-.25,1.25);
    line(velocity,const Color(0xff83a9ef),-12,12);
  }
  @override
  bool shouldRepaint(covariant _TracePainter oldDelegate)=>true;
}
