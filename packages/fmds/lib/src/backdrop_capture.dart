import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'scene_texture.dart';

/// Captures an explicitly isolated background subtree. Foreground components
/// must be siblings, never descendants, of the capture boundary.
class FMBackdropCapture {
  FMBackdropCapture(this.boundaryKey);
  final GlobalKey boundaryKey;
  int _generation = 0;
  bool _disposed = false;

  /// Latest request wins. Returned textures belong to the caller.
  Future<FMSceneTextures?> capture({
    required ui.Image environment,
    required double sigma,
    double pixelRatio = 1,
    Rect? region,
  }) async {
    if (_disposed) throw StateError('Backdrop capture disposed');
    if (!pixelRatio.isFinite || pixelRatio <= 0) {
      throw ArgumentError.value(pixelRatio);
    }
    if (!sigma.isFinite || sigma < 0) throw ArgumentError.value(sigma);
    final generation = ++_generation;
    final boundary = boundaryKey.currentContext?.findRenderObject();
    if (boundary is! RenderRepaintBoundary || !boundary.attached) return null;
    final bounds = Offset.zero & boundary.size;
    if (region != null && (!region.isFinite || region.isEmpty ||
        region.left < 0 || region.top < 0 ||
        region.right > bounds.right || region.bottom > bounds.bottom)) {
      throw ArgumentError.value(region, 'region');
    }
    final retainedEnvironment = environment.clone();
    ui.Image? full, scene, soft;
    try {
      full = await boundary.toImage(pixelRatio: pixelRatio);
      if (_disposed || generation != _generation) return null;
      if (region == null) {
        scene = full.clone();
      } else {
        final pixels = Rect.fromLTRB(region.left * pixelRatio, region.top * pixelRatio,
          region.right * pixelRatio, region.bottom * pixelRatio);
        scene = await fmCropScene(full, pixels, pixels.width.ceil(), pixels.height.ceil());
      }
      soft = await fmBlurTexture(scene, sigma);
      if (_disposed || generation != _generation) return null;
      return FMSceneTextures(scene, soft, retainedEnvironment);
    } finally {
      full?.dispose();
      scene?.dispose();
      soft?.dispose();
      retainedEnvironment.dispose();
    }
  }

  void dispose() {
    _disposed = true;
    _generation++;
  }
}
