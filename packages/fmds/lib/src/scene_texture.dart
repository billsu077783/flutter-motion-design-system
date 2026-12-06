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

/// An independently releasable lease on a scene snapshot. Construction clones
/// the caller's image handles; [retain] shares those owned handles without
/// cloning again. Images exposed by the getters are borrowed: do not dispose
/// them directly. Clone a borrowed image if it must outlive this lease.
class FMSceneTextures {
  factory FMSceneTextures(ui.Image scene, ui.Image soft, ui.Image environment) {
    final ownedScene = scene.clone();
    ui.Image? ownedSoft;
    try {
      ownedSoft = soft.clone();
      final ownedEnvironment = environment.clone();
      return FMSceneTextures._(_FMSceneBacking(
        ownedScene, ownedSoft, ownedEnvironment));
    } catch (_) {
      ownedScene.dispose();
      ownedSoft?.dispose();
      rethrow;
    }
  }

  FMSceneTextures._(this._backing);
  final _FMSceneBacking _backing;
  bool _disposed = false;
  bool get isDisposed => _disposed;

  /// Number of active leases on this snapshot, including this one.
  /// This is a handle-ownership diagnostic, not a GPU memory measurement.
  int get leaseCount {
    _checkAlive();
    return _backing.leases;
  }

  ui.Image get scene { _checkAlive(); return _backing.scene; }
  ui.Image get soft { _checkAlive(); return _backing.soft; }
  ui.Image get environment { _checkAlive(); return _backing.environment; }

  /// Share exactly the same already-aligned scene, blur and environment.
  /// Hosts must use separate snapshots for different viewports or blur levels.
  FMSceneTextures retain() {
    _checkAlive();
    _backing.leases++;
    return FMSceneTextures._(_backing);
  }

  void _checkAlive() {
    if (_disposed) throw StateError('Scene texture lease disposed');
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _backing.leases--;
    if (_backing.leases == 0) {
      _backing.scene.dispose();
      _backing.soft.dispose();
      _backing.environment.dispose();
    }
  }
}

class _FMSceneBacking {
  _FMSceneBacking(this.scene, this.soft, this.environment);
  final ui.Image scene, soft, environment;
  int leases = 1;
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
