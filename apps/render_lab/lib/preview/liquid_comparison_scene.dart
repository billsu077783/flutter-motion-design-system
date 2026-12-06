import 'dart:ui' as ui;
import 'package:flutter/material.dart';

/// Deterministic opaque background textures for the live liquid comparison.
/// The studio and grid variants retain the existing C/C2 source scene.
enum FMLiquidScene {
  studio('Gray studio'),
  darkStudio('Dark studio'),
  grid('Grid'),
  darkGrid('Dark grid'),
  white('Pure white'),
  black('Pure black'),
  typeLarge('Large text'),
  typeSmall('Small text'),
  checker('Checkerboard'),
  vivid('Vivid gradient'),
  artwork('Colorful artwork');

  const FMLiquidScene(this.label);
  final String label;
}

const fmLiquidSceneSize = Size(640,400);

/// Additional C3 scenes. Studio scenes are supplied by the existing generator.
Future<ui.Image> fmLiquidComparisonScene(FMLiquidScene scene) async {
  if (scene.index < FMLiquidScene.white.index) {
    throw ArgumentError.value(scene, 'scene', 'Use the original studio generator');
  }
  final recorder=ui.PictureRecorder();
  final canvas=Canvas(recorder);
  final rect=Offset.zero & fmLiquidSceneSize;
  final paint=Paint();
  void fill(Color color) => canvas.drawRect(rect,paint..shader=null..color=color);
  void text(String value,Offset offset,double size,Color color,
      {FontWeight weight=FontWeight.w700}) {
    final painter=TextPainter(
      text:TextSpan(text:value,style:TextStyle(fontSize:size,color:color,
        fontWeight:weight,letterSpacing:.5,fontFamily:'sans-serif')),
      textDirection:TextDirection.ltr,
    );
    try {
      painter.layout(maxWidth:640);
      painter.paint(canvas,offset);
    } finally {painter.dispose();}
  }
  switch(scene){
    case FMLiquidScene.white:
      fill(Colors.white);
      break;
    case FMLiquidScene.black:
      fill(Colors.black);
      break;
    case FMLiquidScene.typeLarge:
      fill(const Color(0xfff8f6ee));
      text('LIQUID',const Offset(86,65),106,const Color(0xff102030),weight:FontWeight.w900);
      text('FMDS 012345',const Offset(68,184),72,const Color(0xffd43260));
      text('REFRACTION',const Offset(100,290),60,const Color(0xff102030));
      break;
    case FMLiquidScene.typeSmall:
      fill(Colors.white);
      for(var row=0;row<13;row++){
        text('FMDS 0123456789  /  LIQUID OPTICS  /  ABC xyz',
          Offset(14,9+row*30.0),20,
          row.isEven?const Color(0xff112233):const Color(0xff1651b8),
          weight:FontWeight.w500);
      }
      break;
    case FMLiquidScene.checker:
      for(var y=0;y<10;y++){
        for(var x=0;x<16;x++){
          canvas.drawRect(Rect.fromLTWH(x*40.0,y*40.0,40,40),
            paint..color=(x+y).isEven?Colors.white:const Color(0xff17212b));
        }
      }
      break;
    case FMLiquidScene.vivid:
      canvas.drawRect(rect,Paint()..shader=ui.Gradient.linear(
        const Offset(0,0),const Offset(640,400),
        const [Color(0xffec2266),Color(0xfff9c51b),Color(0xff14d8ad),
          Color(0xff1767f2),Color(0xffa42cf5)],
        const [0,.25,.48,.76,1]));
      break;
    case FMLiquidScene.artwork:
      fill(const Color(0xffee365d));
      canvas.drawCircle(const Offset(140,104),145,paint..color=const Color(0xffffd52c));
      canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(260,-80,220,500),
        const Radius.circular(100)),paint..color=const Color(0xff1b52ec));
      final wave=Path()..moveTo(0,280)..cubicTo(170,110,310,440,640,175)
        ..lineTo(640,400)..lineTo(0,400)..close();
      canvas.drawPath(wave,paint..color=const Color(0xff12c9a0));
      canvas.drawCircle(const Offset(510,232),105,paint..color=const Color(0xff802ce9));
      for(var i=0;i<5;i++){
        canvas.drawLine(Offset(32+i*23.0,260),Offset(188+i*23.0,400),
          Paint()..color=const Color(0xfffff5db)..strokeWidth=8);
      }
      text('COLOR',const Offset(192,135),66,Colors.white,weight:FontWeight.w900);
      break;
    default:
      throw StateError('Unsupported comparison scene');
  }
  final picture=recorder.endRecording();
  try{return await picture.toImage(640,400);}finally{picture.dispose();}
}
