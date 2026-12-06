import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:fmds/fmds.dart';

Future<ui.Image> _scene() async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  canvas.drawColor(const ui.Color(0xff254568), ui.BlendMode.src);
  canvas.drawRect(const ui.Rect.fromLTWH(0, 0, 160, 200),
      ui.Paint()..color = const ui.Color(0xffc69c68));
  final picture = recorder.endRecording();
  try {
    return await picture.toImage(320, 200);
  } finally {
    picture.dispose();
  }
}

Future<Uint8List> _render(FMGlassRenderer renderer, ui.Size size) async {
  final recorder = ui.PictureRecorder();
  renderer.paint(ui.Canvas(recorder), size);
  final picture = recorder.endRecording();
  try {
    final image = await picture.toImage(size.width.toInt(), size.height.toInt());
    try {
      final data = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
      return Uint8List.fromList(data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes));
    } finally {
      image.dispose();
    }
  } finally {
    picture.dispose();
  }
}

int _alpha(Uint8List pixels, ui.Size size, int x, int y) =>
    pixels[(y * size.width.toInt() + x) * 4 + 3];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('glass shader renders stable pixels and responds to state', () async {
    final engine = FMGlassEngine(shaderAsset: 'shaders/component_glass.frag');
    addTearDown(engine.dispose);
    await engine.initialize();
    final renderer = engine.createRenderer(FMComponentKind.button);
    addTearDown(renderer.dispose);
    renderer.attach();
    final scene = await _scene();
    addTearDown(scene.dispose);
    renderer.setScene(scene, scene, scene);
    const size = ui.Size(320, 200);
    const parameters = FMParameters(reducedMotion: true);
    renderer.update(const FMComponentState(), parameters);
    final normal = await _render(renderer, size);
    expect(_alpha(normal, size, 160, 100), 255);
    expect(_alpha(normal, size, 0, 0), lessThan(8));
    expect(await _render(renderer, size), orderedEquals(normal));

    renderer.update(const FMComponentState(enabled: false), parameters);
    final disabled = await _render(renderer, size);
    expect(disabled, isNot(orderedEquals(normal)));
    expect(_alpha(disabled, size, 160, 100), 255);

    renderer.update(const FMComponentState(pressed: true), parameters);
    final pressed = await _render(renderer, size);
    expect(_alpha(pressed, size, 45, 100),
        lessThan(_alpha(normal, size, 45, 100)));

    renderer.update(const FMComponentState(), parameters);
    expect(await _render(renderer, size), orderedEquals(normal));
  });

  test('glass shader handles compact, tall and wide geometry', () async {
    final engine = FMGlassEngine(shaderAsset: 'shaders/component_glass.frag');
    addTearDown(engine.dispose);
    await engine.initialize();
    final renderer = engine.createRenderer(FMComponentKind.button);
    addTearDown(renderer.dispose);
    renderer.attach();
    final scene = await _scene();
    addTearDown(scene.dispose);
    renderer.setScene(scene, scene, scene);
    renderer.update(const FMComponentState(), const FMParameters(reducedMotion: true));
    for (final component in [const ui.Size(12, 12), const ui.Size(20, 160), const ui.Size(280, 20)]) {
      const viewport = ui.Size(320, 200);
      renderer.geometry = FMGlassGeometry.fromLayout(viewport, component, 100);
      final pixels = await _render(renderer, viewport);
      expect(_alpha(pixels, viewport, 160, 100), 255);
      expect(_alpha(pixels, viewport, 0, 0), lessThan(8));
    }
  });

  test('responsive glass renders within logical geometry', () async {
    const size = ui.Size(200, 400);
    final engine = FMGlassEngine(
      shaderAsset: 'shaders/component_glass.frag',
      geometry: FMGlassGeometry.fromLayout(size, const ui.Size(120, 60), 20),
    );
    addTearDown(engine.dispose);
    await engine.initialize();
    final renderer = engine.createRenderer(FMComponentKind.button);
    addTearDown(renderer.dispose);
    renderer.attach();
    final scene = await _scene();
    addTearDown(scene.dispose);
    renderer.setScene(scene, scene, scene);
    renderer.update(const FMComponentState(), const FMParameters());
    final pixels = await _render(renderer, size);
    expect(_alpha(pixels, size, 100, 200), 255);
    expect(_alpha(pixels, size, 100, 175), 255);
    expect(_alpha(pixels, size, 100, 140), lessThan(8));
    expect(_alpha(pixels, size, 30, 200), lessThan(32));
  });

  test('quality switches preserve high baseline and geometry', () async {
    final engine = FMGlassEngine(shaderAsset: 'shaders/component_glass.frag');
    addTearDown(engine.dispose);
    await engine.initialize();
    final renderer = engine.createRenderer(FMComponentKind.button);
    addTearDown(renderer.dispose);
    renderer.attach();
    final scene = await _scene();
    addTearDown(scene.dispose);
    renderer.setScene(scene, scene, scene);
    const size = ui.Size(320, 200);
    const state = FMComponentState();
    renderer.update(state, const FMParameters());
    final high = await _render(renderer, size);
    expect(renderer.usingFallback, isFalse);
    renderer.update(state, const FMParameters(quality: FMQuality.medium));
    final medium = await _render(renderer, size);
    expect(renderer.usingFallback, isFalse);
    expect(medium, isNot(orderedEquals(high)));
    renderer.update(state, const FMParameters(quality: FMQuality.low));
    expect(renderer.fallbackReason, 'low quality');
    final low = await _render(renderer, size);
    expect(_alpha(low, size, 160, 100), greaterThan(100));
    expect(_alpha(low, size, 0, 0), 0);
    renderer.update(const FMComponentState(pressed: true),
      const FMParameters(quality: FMQuality.low, reducedMotion: true));
    final pressed = await _render(renderer, size);
    expect(_alpha(pressed, size, 45, 100), lessThan(_alpha(low, size, 45, 100)));
    renderer.update(state, const FMParameters(reducedMotion: true));
    expect(await _render(renderer, size), orderedEquals(high));
  });

  test('missing scene renders fallback and recovers when supplied', () async {
    final engine = FMGlassEngine(shaderAsset: 'shaders/component_glass.frag');
    addTearDown(engine.dispose);
    await engine.initialize();
    final renderer = engine.createRenderer(FMComponentKind.button);
    addTearDown(renderer.dispose);
    renderer.attach();
    const size = ui.Size(320, 200);
    expect(renderer.fallbackReason, 'scene unavailable');
    expect(_alpha(await _render(renderer, size), size, 160, 100), greaterThan(100));
    final scene = await _scene();
    addTearDown(scene.dispose);
    renderer.setScene(scene, scene, scene);
    expect(renderer.usingFallback, isFalse);
    expect(_alpha(await _render(renderer, size), size, 160, 100), 255);
    renderer.detach();
    expect(_alpha(await _render(renderer, size), size, 160, 100), 0);
  });

  test('shader initialization failure supports fallback and strict mode', () async {
    final engine = FMGlassEngine(shaderAsset: 'shaders/absent.frag');
    addTearDown(engine.dispose);
    await engine.initialize();
    expect(engine.shaderError, isNotNull);
    final renderer = engine.createRenderer(FMComponentKind.button);
    addTearDown(renderer.dispose);
    renderer.attach();
    expect(renderer.fallbackReason, 'shader unavailable');
    const size = ui.Size(320, 200);
    expect(_alpha(await _render(renderer, size), size, 160, 100), greaterThan(100));
    final strict = FMGlassEngine(shaderAsset: 'shaders/absent.frag', allowShaderFallback: false);
    addTearDown(strict.dispose);
    await expectLater(strict.initialize(), throwsA(anything));
  });

  test('shared scene leases preserve pixels across renderer release and rebinding', () async {
    final engine = FMGlassEngine(shaderAsset: 'shaders/component_glass.frag');
    addTearDown(engine.dispose);
    await engine.initialize();
    final a = engine.createRenderer(FMComponentKind.button);
    final b = engine.createRenderer(FMComponentKind.card);
    addTearDown(a.dispose);
    addTearDown(b.dispose);
    a.attach();
    b.attach();
    const size = ui.Size(320, 200);
    const state = FMComponentState();
    const parameters = FMParameters(reducedMotion: true);
    a.update(state, parameters);
    b.update(state, parameters);
    final source = await _scene();
    final snapshot = FMSceneTextures(source, source, source);
    addTearDown(snapshot.dispose);
    a.setScene(source, source, source);
    source.dispose();
    final legacy = await _render(a, size);
    a.setSceneTextures(snapshot);
    b.setSceneTextures(snapshot);
    expect(snapshot.leaseCount, 3);
    expect(await _render(a, size), orderedEquals(legacy));
    expect(await _render(b, size), orderedEquals(legacy));
    for (var i = 0; i < 10; i++) {
      a.setSceneTextures(snapshot);
      expect(snapshot.leaseCount, 3);
    }
    b.setSceneTextures(snapshot, dark: true);
    expect(snapshot.leaseCount, 3);
    expect(await _render(a, size), orderedEquals(legacy));
    expect(await _render(b, size), isNot(orderedEquals(legacy)));
    b.setSceneTextures(snapshot);
    a.detach();
    expect(snapshot.leaseCount, 2);
    expect(a.usingFallback, isTrue);
    snapshot.dispose();
    expect(await _render(b, size), orderedEquals(legacy));
    expect(() => b.setSceneTextures(snapshot), throwsStateError);
    expect(await _render(b, size), orderedEquals(legacy));
    b.dispose();
    expect(() => b.setSceneTextures(snapshot), throwsStateError);
  });

  test('replacing shared scene leaves other renderers on old snapshot', () async {
    final engine = FMGlassEngine(shaderAsset: 'shaders/component_glass.frag');
    addTearDown(engine.dispose);
    await engine.initialize();
    final a = engine.createRenderer(FMComponentKind.button);
    final b = engine.createRenderer(FMComponentKind.button);
    addTearDown(a.dispose);
    addTearDown(b.dispose);
    a.attach(); b.attach();
    final image = await _scene();
    final old = FMSceneTextures(image, image, image);
    final next = FMSceneTextures(image, image, image);
    image.dispose();
    addTearDown(old.dispose); addTearDown(next.dispose);
    a.setSceneTextures(old);
    b.setSceneTextures(old);
    a.setSceneTextures(next);
    expect(old.leaseCount, 2);
    expect(next.leaseCount, 2);
    a.dispose();
    expect(next.leaseCount, 1);
    expect(old.leaseCount, 2);
    b.dispose();
    expect(old.leaseCount, 1);
  });

}
