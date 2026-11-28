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
  FMSceneTextures(ui.Image scene, ui.Image soft, ui.Image environment)
      : scene = scene.clone(), soft = soft.clone(), environment = environment.clone();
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
