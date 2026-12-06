import 'dart:ui' as ui;
import 'package:flutter_test/flutter_test.dart';
import 'package:fmds/fmds.dart';

Future<ui.Image> image() async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  canvas.drawRect(const ui.Rect.fromLTWH(0,0,4,4), ui.Paint()..color = const ui.Color(0xffff0000));
  final picture = recorder.endRecording();
  try { return await picture.toImage(4,4); } finally { picture.dispose(); }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('owned textures survive source release and dispose idempotently', () async {
    final source = await image();
    final textures = FMSceneTextures(source, source, source);
    source.dispose();
    expect(textures.scene.width, 4);
    expect(await textures.scene.toByteData(), isNotNull);
    textures.dispose();
    textures.dispose();
  });
  test('independent texture owners can be released in either order', () async {
    final source = await image();
    final first = FMSceneTextures(source, source, source);
    final second = FMSceneTextures(first.scene, first.soft, first.environment);
    source.dispose();
    first.dispose();
    try {
      expect(await second.scene.toByteData(), isNotNull);
      expect(await second.soft.toByteData(), isNotNull);
      expect(await second.environment.toByteData(), isNotNull);
    } finally {
      second.dispose();
    }
  });
  test('blur validates input and does not consume the source', () async {
    final source = await image();
    try {
      await expectLater(fmBlurTexture(source, -1), throwsArgumentError);
      await expectLater(fmBlurTexture(source, double.nan), throwsArgumentError);
      final blurred = await fmBlurTexture(source, 0);
      try {
        final actual = (await blurred.toByteData())!;
        final expected = (await source.toByteData())!;
        expect(actual.buffer.asUint8List(actual.offsetInBytes, actual.lengthInBytes),
            expected.buffer.asUint8List(expected.offsetInBytes, expected.lengthInBytes));
      } finally {
        blurred.dispose();
      }
      expect(await source.toByteData(), isNotNull);
    } finally {
      source.dispose();
    }
  });
  test('background crop preserves expected pixels', () async {
    final source = await image();
    try {
      final crop = await fmCropScene(source, const ui.Rect.fromLTWH(1,1,2,2), 2,2);
      try {
        final bytes = (await crop.toByteData())!;
        expect(bytes.getUint32(0), 0xff0000ff);
        expect(crop.width, 2);
      } finally { crop.dispose(); }
      await expectLater(fmCropScene(source, const ui.Rect.fromLTWH(-1,0,2,2),2,2), throwsArgumentError);
    } finally { source.dispose(); }
  });
  test('retained leases share handles and survive arbitrary release order', () async {
    final source = await image();
    final owner = FMSceneTextures(source, source, source);
    source.dispose();
    final first = owner.retain();
    final second = owner.retain();
    final borrowed = owner.scene;
    expect(first.scene, same(borrowed));
    expect(second.soft, same(owner.soft));
    expect(owner.leaseCount, 3);
    owner.dispose();
    owner.dispose();
    expect(owner.isDisposed, isTrue);
    expect(() => owner.retain(), throwsStateError);
    expect(() => owner.scene, throwsStateError);
    expect(first.leaseCount, 2);
    second.dispose();
    expect(first.leaseCount, 1);
    expect(await first.scene.toByteData(), isNotNull);
    first.dispose();
    expect(first.isDisposed, isTrue);
    expect(() => first.environment, throwsStateError);
  });

  test('retained snapshot can be reused while a new snapshot replaces it', () async {
    final source = await image();
    final owner = FMSceneTextures(source, source, source);
    final retained = owner.retain();
    final next = FMSceneTextures(owner.scene, owner.soft, owner.environment);
    source.dispose();
    owner.dispose();
    expect(next.leaseCount, 1);
    expect(retained.leaseCount, 1);
    expect(next.scene, isNot(same(retained.scene)));
    retained.dispose();
    try {
      expect(await next.scene.toByteData(), isNotNull);
    } finally { next.dispose(); }
  });

}
