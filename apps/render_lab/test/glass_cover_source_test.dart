import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fmds_render_lab/preview/glass_cover_source.dart';

void main(){
  const source=Size(1024,640);
  test('cover crop matches each gallery viewport',(){
    expect(fmGlassCoverSource(source,1.6),const Rect.fromLTWH(0,0,1024,640));
    expect(fmGlassCoverSource(source,1),const Rect.fromLTWH(192,0,640,640));
    expect(fmGlassCoverSource(source,.8),const Rect.fromLTWH(256,0,512,640));
    final wide=fmGlassCoverSource(source,2.4);
    expect(wide.left,closeTo(0,.00001));
    expect(wide.width,closeTo(1024,.00001));
    expect(wide.center,source.center(Offset.zero));
    expect(wide.width/wide.height,closeTo(2.4,.00001));
  });
  test('invalid geometry rejected',(){
    expect(()=>fmGlassCoverSource(source,0),throwsArgumentError);
    expect(()=>fmGlassCoverSource(source,double.nan),throwsArgumentError);
    expect(()=>fmGlassCoverSource(Size.zero,1),throwsArgumentError);
  });
}
