import 'dart:io';

/// The frozen lab shader is the single optical source. Component-specific
/// geometry and compositing are explicit transformations, not copied optics.
void main(List<String> args) {
  final source = File('shaders/fd2_glass.frag').readAsStringSync();
  var output = source;
  const replacements = <String, String>{
    "uniform sampler2D scene;": "uniform vec2 componentHalfSize;\nuniform float componentRadius;\nuniform sampler2D scene;",
    "vec2 bounds(){return vec2(124.,max(8.,33.+35.*progress));}": "vec2 bounds(){return max(vec2(1.),componentHalfSize*(1.-.14*clamp(progress,-.2,1.2)));}",
    "float radius(){return clamp(true?40.*(.72-.34*progress):bounds().y*(1.-progress)+15.2*progress,4.,bounds().y);}": "float radius(){return clamp(componentRadius,0.,min(bounds().x,bounds().y));}",
    " float alpha=clamp(.5-d,0.,1.);if(alpha<=0.){fragColor=vec4(bg,1.);return;}": " float alpha=clamp(.5-d,0.,1.);if(alpha<=0.){fragColor=vec4(0.,0.,0.,sh);return;}",
    " fragColor=vec4(mix(bg,outputColor,alpha),1.);": " fragColor=vec4(outputColor*alpha,alpha+sh*(1.-alpha));",
  };
  for (final entry in replacements.entries) {
    if (entry.key.allMatches(output).length != 1) {
      throw StateError('Optical source contract changed: ${entry.key}');
    }
    output = output.replaceFirst(entry.key, entry.value);
  }
  // Apply responsive viewport mapping after the frozen optical transformations.
  const viewportReplacements = <String, String>{
    "uniform float componentRadius;": "uniform float componentRadius;\nuniform vec2 opticalViewport;",
    "p/vec2(320.,200.)": "p/opticalViewport",
    "FlutterFragCoord().xy/size*vec2(320.,200.)": "FlutterFragCoord().xy/size*opticalViewport",
    "xy-vec2(160.,100.)": "xy-opticalViewport*.5",
    "size.x/320.": "size.x/opticalViewport.x",
  };
  for (final entry in viewportReplacements.entries) {
    if (!output.contains(entry.key)) {
      throw StateError('Viewport source contract changed: ${entry.key}');
    }
    output = output.replaceAll(entry.key, entry.value);
  }
  final target = File('../../packages/fmds/shaders/component_glass.frag');
  if (args.contains('--check')) {
    if (target.readAsStringSync() != output) {
      stderr.writeln('Generated component shader is stale.');
      exitCode = 1;
    }
  } else {
    target.writeAsStringSync(output);
  }
}
