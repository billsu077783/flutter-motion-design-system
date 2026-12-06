import 'dart:ui' as ui;
import 'package:flutter_test/flutter_test.dart';
import 'package:fmds_render_lab/preview/preview_environment.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('studio environment produces opaque 256x256 texture repeatedly', () async {
    Future<List<int>> sample() async {
      final image=await fmMakeEnvironment();
      try {
        expect(image.width,256);
        expect(image.height,256);
        final bytes=(await image.toByteData(format:ui.ImageByteFormat.rawRgba))!;
        final pixels=bytes.buffer.asUint8List(bytes.offsetInBytes,bytes.lengthInBytes);
        expect(pixels.length,256*256*4);
        for(var i=3;i<pixels.length;i+=4){
          if(pixels[i]!=255)fail('Environment must be opaque at pixel ${i~/4}');
        }
        expect(pixels.sublist(0,3),isNot(orderedEquals(pixels.sublist((128*256)*4,(128*256)*4+3))));
        return pixels.toList();
      }finally{image.dispose();}
    }
    final first=await sample();
    expect(await sample(),orderedEquals(first));
  });
}
