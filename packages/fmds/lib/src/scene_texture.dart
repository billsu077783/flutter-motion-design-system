import 'dart:ui' as ui;

/// Produces a separate blurred texture without taking ownership of the source.
Future<ui.Image> fmBlurTexture(ui.Image source, double sigma) async {
  if (!sigma.isFinite || sigma < 0) throw ArgumentError.value(sigma);
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  final paint = ui.Paint();
  if (sigma > 0) {
    paint.imageFilter = ui.ImageFilter.blur(
      sigmaX: sigma, sigmaY: sigma, tileMode: ui.TileMode.clamp);
  }
  canvas.drawImage(source, ui.Offset.zero, paint);
  final picture = recorder.endRecording();
  try {
    return await picture.toImage(source.width, source.height);
  } finally {
    picture.dispose();
  }
}

/// Owns independent handles; callers may release their original handles.
class FMSceneTextures {
  factory FMSceneTextures(ui.Image scene, ui.Image soft, ui.Image environment) {
    final ownedScene = scene.clone();
    ui.Image? ownedSoft;
    try {
      ownedSoft = soft.clone();
      final ownedEnvironment = environment.clone();
      return FMSceneTextures._(ownedScene, ownedSoft, ownedEnvironment);
    } catch (_) {
      ownedScene.dispose();
      ownedSoft?.dispose();
      rethrow;
    }
  }

  FMSceneTextures._(this.scene, this.soft, this.environment);
  final ui.Image scene, soft, environment;
  bool _disposed = false;
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    scene.dispose();
    soft.dispose();
    environment.dispose();
  }
}

/// Extracts a component-aligned region from a host-provided background image.
/// The host must capture only layers behind the component, not the component itself.
Future<ui.Image> fmCropScene(ui.Image source, ui.Rect region, int width, int height) async {
  if (width <= 0 || height <= 0 || !region.isFinite || region.isEmpty ||
      region.left < 0 || region.top < 0 ||
      region.right > source.width || region.bottom > source.height) {
    throw ArgumentError('Invalid background region or output dimensions');
  }
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  canvas.drawImageRect(source, region, ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
    ui.Paint()..filterQuality = ui.FilterQuality.medium);
  final picture = recorder.endRecording();
  try {
    return await picture.toImage(width, height);
  } finally {
    picture.dispose();
  }
}
