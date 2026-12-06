import 'package:flutter/painting.dart';

/// The same centered source rect as RawImage(fit: BoxFit.cover).
/// Texture coordinates must cover the visible viewport, not the full source.
Rect fmGlassCoverSource(Size source, double aspectRatio) {
  if (source.isEmpty || !source.isFinite ||
      !aspectRatio.isFinite || aspectRatio <= 0) {
    throw ArgumentError('Invalid cover geometry');
  }
  final target=Size(aspectRatio,1);
  final fitted=applyBoxFit(BoxFit.cover,source,target);
  return Alignment.center.inscribe(fitted.source,Offset.zero & source);
}
