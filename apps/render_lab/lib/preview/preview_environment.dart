import 'dart:ui' as ui;
import 'package:flutter/material.dart';

Future<ui.Image> fmMakeEnvironment() async {
 final rec=ui.PictureRecorder();final c=Canvas(rec);
 const rect=Rect.fromLTWH(0,0,256,256);
 c.drawRect(rect,Paint()..shader=ui.Gradient.linear(const Offset(0,0),const Offset(0,256),const [Color(0xffe8f3ff),Color(0xff849bb8),Color(0xffdbe8fa)],const [0.0,0.5,1.0]));
 for(final box in [const Rect.fromLTWH(12,18,232,38),const Rect.fromLTWH(180,72,42,150),const Rect.fromLTWH(20,208,170,24)]){
 c.drawRRect(RRect.fromRectAndRadius(box,const Radius.circular(12)),Paint()..color=const Color(0xfff9fcff)..maskFilter=const MaskFilter.blur(BlurStyle.normal,7));
 }
 final pic=rec.endRecording();try{return await pic.toImage(256,256);}finally{pic.dispose();}
}
