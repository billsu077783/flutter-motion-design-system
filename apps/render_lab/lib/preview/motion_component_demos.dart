import 'package:flutter/material.dart';
import 'package:fmds/fmds.dart';
import 'motion_elastic_position.dart';

/// Actual interactive preview widgets driven by the shared FMDS scheduler.
/// No implicit Flutter animation or production material engine is used.
class FMMotionComponentDemos extends StatefulWidget {
  const FMMotionComponentDemos({super.key,required this.scheduler,
    required this.spring,required this.physics,required this.onChanged});
  final FMMotionScheduler scheduler;
  final bool spring;
  final FMMotionPhysics physics;
  final VoidCallback onChanged;
  @override
  State<FMMotionComponentDemos> createState()=>_FMMotionComponentDemosState();
}
class _FMMotionComponentDemosState extends State<FMMotionComponentDemos> {
  late final FMScheduledMotion press, toggle, segment, expand, sheet;
  bool toggled=false, expanded=false, shown=false;
  int selected=0, taps=0;
  bool releaseQueued=false, releaseScheduled=false;
  int? pressPointer;
  static const accent=Color(0xff78e4d0);
  static const panel=Color(0xff182633);

  @override
  void initState(){
    super.initState();
    press=widget.scheduler.createMotion();
    toggle=widget.scheduler.createMotion();
    segment=widget.scheduler.createMotion();
    expand=widget.scheduler.createMotion();
    sheet=widget.scheduler.createMotion();
  }
  @override
  void dispose(){
    for(final m in [press,toggle,segment,expand,sheet]){m.detach();}
    super.dispose();
  }
  void move(FMScheduledMotion m,double value){
    if(widget.spring){m.springTo(value,widget.physics);}
    else{m.curveTo(value,const Duration(milliseconds:360));}
    widget.onChanged();
  }
  void beginPress(int pointer) {
    if(pressPointer!=null)return;
    pressPointer=pointer;
    releaseQueued=false;
    move(press,1);
  }
  void endPress(int pointer,{bool cancel=false}) {
    if(pressPointer!=pointer)return;
    pressPointer=null;
    if(cancel||widget.scheduler.policy.reducedMotion||
        press.sample.value>=.45) {
      releaseQueued=false;
      move(press,0);
    }else{
      // A quick tap may end before the first scheduler sample. Let the
      // compression become visible, then retarget from its live velocity.
      releaseQueued=true;
      widget.onChanged();
    }
  }
  void cancelPress() {
    final pointer=pressPointer;
    if(pointer!=null)endPress(pointer,cancel:true);
    else if(releaseQueued){
      releaseQueued=false;
      move(press,0);
    }
  }
  void checkReleaseAfterPaint() {
    if(!releaseQueued||releaseScheduled||
        (press.sample.value<.45&&
          press.status!=FMMotionStatus.completed&&
          !widget.scheduler.policy.reducedMotion))return;
    releaseScheduled=true;
    WidgetsBinding.instance.addPostFrameCallback((_){
      releaseScheduled=false;
      if(!mounted||!releaseQueued||pressPointer!=null)return;
      releaseQueued=false;
      move(press,0);
    });
  }
  double unit(FMScheduledMotion m)=>m.sample.value.clamp(0.0,1.0).toDouble();
  double deco(double v)=>widget.scheduler.policy.decorativeOffset(v);
  Widget section(String title,String hint,Widget child)=>Container(
    margin:const EdgeInsets.only(bottom:14),padding:const EdgeInsets.all(12),
    decoration:BoxDecoration(color:panel,borderRadius:BorderRadius.circular(14)),
    child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text(title,style:const TextStyle(fontWeight:FontWeight.bold)),
      const SizedBox(height:4),Text(hint,style:const TextStyle(fontSize:12,color:Color(0xffaabacb))),
      const SizedBox(height:14),child,
    ]),
  );

  @override
  Widget build(BuildContext context){
    checkReleaseAfterPaint();
    final t=unit(toggle), s=unit(expand), q=unit(sheet);
    final pressed=fmMotionElasticPosition(press.sample.value,0,1,.35);
    final expansion=fmMotionElasticPosition(expand.sample.value,0,1,.18);
    final panelPosition=fmMotionElasticPosition(sheet.sample.value,0,1,.10);
    final thumbPosition=fmMotionElasticPosition(toggle.sample.value,0,1,.25);
    return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      section('01 / Button press','Tap briefly or hold. Compression is visible even on short taps; release preserves spring velocity.',Center(
        child:Semantics(button:true,label:'Motion demo button',child:Listener(
          key:const ValueKey('demo-press'),behavior:HitTestBehavior.opaque,
          onPointerDown:(event)=>beginPress(event.pointer),
          onPointerUp:(event)=>endPress(event.pointer),
          onPointerCancel:(event)=>endPress(event.pointer,cancel:true),
          child:GestureDetector(behavior:HitTestBehavior.opaque,
          onTapCancel:cancelPress,onTap:(){setState(()=>taps++);},
          child:Transform.scale(key:const ValueKey('demo-press-scale'),
            scale:1-deco(.12*pressed),
            child:Container(width:180,height:52,alignment:Alignment.center,
              decoration:BoxDecoration(color:accent,borderRadius:BorderRadius.circular(18)),
              child:Text('Press me · $taps',style:const TextStyle(color:Color(0xff102a2c),fontWeight:FontWeight.w700))),
          ),
        ))),
      )),
      section('02 / Toggle','Reverse repeatedly before the thumb settles. State stays correct.',
        Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
          Text(toggled?'Enabled':'Disabled'),
          Semantics(toggled:toggled,button:true,child:GestureDetector(
            key:const ValueKey('demo-toggle'),onTap:(){setState(()=>toggled=!toggled);move(toggle,toggled?1:0);},
            child:Padding(padding:const EdgeInsets.symmetric(horizontal:12),
            child:Container(width:84,height:44,padding:const EdgeInsets.all(4),
              decoration:BoxDecoration(color:Color.lerp(const Color(0xff465568),accent,t),
                borderRadius:BorderRadius.circular(22)),
              child:Stack(clipBehavior:Clip.none,children:[
                Positioned(left:40*thumbPosition,top:0,
                  child:Container(key:const ValueKey('demo-thumb'),width:36,height:36,
                    decoration:const BoxDecoration(color:Colors.white,shape:BoxShape.circle))),
              ]),
            )),
          )),
        ]),
      ),
      section('03 / Segmented control','Tap distant tabs rapidly; indicator retargets from its current position.',
        LayoutBuilder(builder:(context,c){
          final width=(c.maxWidth-36)/3;
          final position=fmMotionElasticPosition(segment.sample.value*width,0,2*width,16);
          return Padding(padding:const EdgeInsets.symmetric(horizontal:18),child:SizedBox(height:46,child:Stack(clipBehavior:Clip.none,children:[
            Positioned.fill(child:DecoratedBox(decoration:BoxDecoration(
              color:const Color(0xff0e1922),borderRadius:BorderRadius.circular(12)))),
            Positioned(left:position,
              top:3,bottom:3,width:width,child:Container(key:const ValueKey('demo-indicator'),
                margin:const EdgeInsets.symmetric(horizontal:3),
                decoration:BoxDecoration(color:accent,borderRadius:BorderRadius.circular(9)))),
            Row(children:[for(var i=0;i<3;i++)Expanded(child:GestureDetector(
              key:ValueKey('demo-tab-$i'),behavior:HitTestBehavior.opaque,
              onTap:(){setState(()=>selected=i);move(segment,i.toDouble());},
              child:Center(child:Text(['Day','Week','Month'][i],
                style:TextStyle(color:selected==i?const Color(0xff0e2528):Colors.white))),
            ))]),
          ])));
        }),
      ),
      section('04 / Expandable card','Expand and collapse mid-motion. Content reveal follows the same controller.',
        Column(children:[
          GestureDetector(key:const ValueKey('demo-expand'),behavior:HitTestBehavior.opaque,
            onTap:(){setState(()=>expanded=!expanded);move(expand,expanded?1:0);},
            child:Row(children:[const Expanded(child:Text('Project details')),
              Transform.rotate(angle:3.14159*expansion,child:const Icon(Icons.keyboard_arrow_down))])),
          ClipRect(child:Align(alignment:Alignment.topCenter,heightFactor:expansion<0?0:expansion,
            child:Opacity(opacity:s,child:const Padding(padding:EdgeInsets.only(top:12,bottom:4),
              child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                Text('Design system'),SizedBox(height:8),
                LinearProgressIndicator(value:.72),SizedBox(height:8),
                Text('72% complete · 3 active workstreams'),
              ]),
            )),
          )),
        ]),
      ),
      section('05 / Panel transition','Open and close during motion. A local overlay tests translation and fade.',
        Column(children:[
          OutlinedButton(key:const ValueKey('demo-sheet'),onPressed:(){
            setState(()=>shown=!shown);move(sheet,shown?1:0);
          },child:Text(shown?'Close panel':'Open panel')),
          const SizedBox(height:8),
          SizedBox(height:170,child:ClipRRect(borderRadius:BorderRadius.circular(12),child:Stack(children:[
            const Positioned.fill(child:ColoredBox(color:Color(0xff0d1822),
              child:Center(child:Text('Content behind panel')))),
            Positioned.fill(child:IgnorePointer(child:ColoredBox(color:Colors.black.withValues(alpha:.35*q)))),
            Positioned(left:8,right:8,bottom:-140*(1-panelPosition),height:138,child:IgnorePointer(
              ignoring:!shown,child:Opacity(opacity:q,child:Container(
                key:const ValueKey('demo-panel'),
                decoration:BoxDecoration(color:const Color(0xff34495c),borderRadius:BorderRadius.circular(14)),
                padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.start,
                  children:[const Text('Quick settings',style:TextStyle(fontWeight:FontWeight.bold)),
                    const SizedBox(height:8),const Text('Shared FMDS motion'),
                    const Spacer(),TextButton(onPressed:(){setState(()=>shown=false);move(sheet,0);},
                      child:const Text('Dismiss'))]),
              )),
            )),
          ]))),
        ]),
      ),
    ]);
  }
}
