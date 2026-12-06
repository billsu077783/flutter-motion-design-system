import 'dart:ui' as ui;
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'preview_environment.dart';
import 'glass_cover_source.dart';
import 'preview_shell.dart';
import 'parameter_inspector.dart';
import 'preview_style.dart';
import 'package:fmds/fmds.dart';

class FMButtonPreview extends StatefulWidget {
  const FMButtonPreview({super.key});
  @override
  State<FMButtonPreview> createState() => _FMButtonPreviewState();
}

class _FMButtonPreviewState extends State<FMButtonPreview> with TickerProviderStateMixin {
  final engine = FMGlassEngine();
  final backdropKey = GlobalKey();
  late final backdropCapture = FMBackdropCapture(backdropKey);
  late final refresh = FMBackdropRefresh(captureBackdrop);
  bool autoBackdrop = true;
  FMQuality quality = FMQuality.high;
  Size? lastViewport;
  double widthFactor = 1, heightFactor = 1;
  double radiusFactor = 1;
  double viewportRatio = 1.6;
  FMGlassGeometry get geometry => FMGlassGeometry.fromLayout(
    FMGlassGeometry.referenceSize, Size(248 * widthFactor, 66 * heightFactor),
    28.8 * radiusFactor);
  void changeRadius(double radius) => setState(() => radiusFactor = radius);
  void changeGeometry(double width, double height) =>
    setState(() { widthFactor = width; heightFactor = height; });
  static const motionControls = [
    FMNumericParameter('mass', 'Mass', .5, 3, 1, 25),
    FMNumericParameter('stiffness', 'Stiffness', 60, 380, 180, 320),
    FMNumericParameter('damping', 'Damping', 4, 70, 12, 66),
    FMNumericParameter('animationSpeed', 'Animation speed', .25, 2, 1, 35),
    FMNumericParameter('motionIntensity', 'Motion intensity', 0, 1, 1, 20),
  ];
  static const materialControls = [
    FMNumericParameter('refraction', 'Refraction', 0, 48, 24, 48),
    FMNumericParameter('blur', 'Blur', 0, 18, 5, 36),
    FMNumericParameter('roughness', 'Roughness', 0, .65, .08, 65),
    FMNumericParameter('dispersion', 'Dispersion', 0, .3, .05, 30),
    FMNumericParameter('highlightIntensity', 'Highlight intensity', 0, 2, 1, 40),
    FMNumericParameter('materialIntensity', 'Material intensity', 0, 2, 1, 40),
    FMNumericParameter('ambientIntensity', 'Ambient intensity', 0, 2, 1, 40),
  ];
  final values = <String, double>{};
  double value(String id, double fallback) => values[id] ?? fallback;
  double get blurSigma => math.sqrt(math.pow(value('blur', 5), 2) + math.pow(value('roughness', .08), 2) * 81);
  void applyParameters() {
    runtime?.configure((renderer) {
      if (renderer is FMGlassRenderer) {
        renderer.setMaterial(FMGlassMaterial(overrides: {
          for (final key in [FMGlassParameter.refraction, FMGlassParameter.blur,
            FMGlassParameter.roughness, FMGlassParameter.dispersion])
            if (values.containsKey(key.name)) key: values[key.name]!,
        }));
        renderer.spring = FMSpringParameters(mass: value('mass', 1),
          stiffness: value('stiffness', 180), damping: value('damping', 12));
      }
    });
  }
  void changeParameter(String id, double next) {
    setState(() => values[id] = next);
    applyParameters();
  }
  Future<void> finishParameter(String id, double next) async {
    if (id == 'blur' || id == 'roughness') {
      await refreshBlur();
    }
  }
  /// Reuse the existing sharp scene and environment; only regenerate blur.
  Future<void> refreshBlur() async {
    final current = textures;
    if (current == null || loading || capturing) return;
    setState(() => loading = true);
    final scene = current.scene.clone();
    final environment = current.environment.clone();
    ui.Image? soft;
    FMSceneTextures? next;
    try {
      soft = await fmBlurTexture(scene, blurSigma * scene.width / 320);
      if (!mounted) return;
      next = FMSceneTextures(scene, soft, environment);
      textures = next;
      try {
        runtime!.refreshResources();
      } catch (_) {
        textures = current;
        rethrow;
      }
      next = null;
      current.dispose();
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      next?.dispose();
      scene.dispose();
      environment.dispose();
      soft?.dispose();
      if (mounted) setState(() => loading = false);
    }
  }
  bool capturing = false;
  bool liveBackdrop = false;
  FMComponentRuntime? runtime;
  ui.Image? background;
  String? error;
  String resourceStage = 'idle';
  int taps = 0;
  bool enabled = true, reduced = false, dark = false, loading = false;
  FMSceneTextures? textures;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load({bool? theme}) async {
    if (loading) return;
    setState(() { loading = true; error = null; resourceStage = 'shader'; });
    final mode = theme ?? dark;
    final ratio = viewportRatio;
    ui.Image? scene, aligned, soft, environment;
    FMComponentRuntime? next;
    try {
      await engine.initialize();
      if (!mounted) return;
      resourceStage = 'scene image';
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder)..scale(3.2);
      final colors = mode ? const [Color(0xff44374d), Color(0xff304967), Color(0xff4d4668), Color(0xff325b60)] : const [Color(0xffe6b9ae), Color(0xff829fc9), Color(0xffc4b5e4), Color(0xff85bdb8)];
      for (var i = 0; i < 16; i++) {
        canvas.drawRect(Rect.fromLTWH(i * 20.0, 0, 20, 200), Paint()..color = colors[i % 4]);
      }
      canvas.drawCircle(const Offset(96.875, 81.25), 43.75, Paint()..color = Color(mode ? 0xff92b6e8 : 0xff344968));
      canvas.drawCircle(const Offset(221.875, 118.75), 51.25, Paint()..color = Color(mode ? 0xffd8a56d : 0xfff4dfaf));
      final picture = recorder.endRecording();
      try { scene = await picture.toImage(1024, 640); } finally { picture.dispose(); }
      final sourceSize=Size(scene.width.toDouble(),scene.height.toDouble());
      final sourceRect=fmGlassCoverSource(sourceSize,ratio);
      resourceStage = 'aligned scene';
      aligned=sourceRect==(Offset.zero & sourceSize)
        ? scene.clone()
        : await fmCropScene(scene,sourceRect,sourceRect.width.round(),sourceRect.height.round());
      resourceStage = 'blur texture';
      soft = await fmBlurTexture(aligned, blurSigma * aligned.width / 320);
      // The studio environment is theme-independent; reuse the existing image.
      resourceStage = 'environment texture';
      environment = textures?.environment.clone() ?? await fmMakeEnvironment();
      if (!mounted) return;
      final sceneImage = scene;
      final softImage = soft;
      final environmentImage = environment;
      final previousTextures = textures;
      final previousBackground = background;
      resourceStage = 'texture ownership';
      final owned = FMSceneTextures(aligned, softImage, environmentImage);
      final previousDark = dark;
      // Commit the theme and matching cropped textures in the same synchronous turn.
      dark = mode;
      textures = owned;
      try {
        resourceStage = 'runtime binding';
        if (runtime == null) {
          next = FMComponentRuntime(kind: FMComponentKind.button, engine: engine, vsync: this,
            configureRenderer: (renderer) {
              final current = textures;
              if (renderer is FMGlassRenderer && current != null) {
                renderer.setSceneTextures(current, dark: dark);
              }
            });
        } else {
          runtime!.refreshResources();
        }
      } catch (_) {
        textures = previousTextures;
        dark = previousDark;
        owned.dispose();
        rethrow;
      }
      setState(() {
        runtime = next ?? runtime;
        resourceStage = 'ready';
        background = sceneImage.clone();
        liveBackdrop = false;
      });
      next = null;
      if (autoBackdrop) refresh.invalidate();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        previousBackground?.dispose();
        previousTextures?.dispose();
      });
    } catch (e, stack) {
      debugPrint('GLASS INIT ERROR [$resourceStage]: $e\n$stack');
      if (mounted) setState(() => error = '[$resourceStage] $e');
    } finally {
      next?.dispose();
      scene?.dispose();
      aligned?.dispose();
      soft?.dispose();
      environment?.dispose();
      if (mounted) setState(() => loading = false);
      if (mounted && autoBackdrop) refresh.invalidate();
    }
  }

  Future<void> captureBackdrop() async {
    if (capturing || loading || textures == null) return;
    final viewport = lastViewport;
    if (viewport == null || viewport.isEmpty) return;
    setState(() => capturing = true);
    FMSceneTextures? next;
    try {
      next = await backdropCapture.capture(environment: textures!.environment,
        sigma: blurSigma * viewport.width * 2 / 320, pixelRatio: 2);
      if (mounted && lastViewport != viewport) {
        if (autoBackdrop) refresh.invalidate();
        return;
      }
      if (!mounted || next == null) return;
      final previous = textures;
      textures = next;
      try {
        runtime!.refreshResources();
      } catch (_) {
        textures = previous;
        rethrow;
      }
      next = null;
      previous?.dispose();
      setState(() => liveBackdrop = true);
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      next?.dispose();
      if (mounted) {
        setState(() => capturing = false);
        if (autoBackdrop && lastViewport != viewport) refresh.invalidate();
      }
    }
  }

  @override
  void dispose() {
    refresh.dispose();
    backdropCapture.dispose();
    runtime?.dispose();
    background?.dispose();
    textures?.dispose();
    engine.dispose();
    super.dispose();
  }

  Widget control(String label, VoidCallback? action) => OutlinedButton(
    style: OutlinedButton.styleFrom(foregroundColor: const Color(0xffe5edf5),
      side: const BorderSide(color: Color(0xff293746)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6))),
    onPressed: action, child: Text(label));

  @override
  Widget build(BuildContext context) => FMPreviewShell(
      section: '02 / COMPONENT PREVIEW', title: 'Button',
      subtitle: 'GLASS 1.0 / OPTICAL BASELINE 0.4.11',
      back: control('< INDEX', () => Navigator.of(context).maybePop()),
      children: [
        const Text('01 / LIVE COMPONENT', style: TextStyle(color: Color(0xff78e4d0), fontSize: 12)),
        const SizedBox(height: 10),
        Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: const Color(0xff101b26),
          border: Border.all(color: const Color(0xff293746)), borderRadius: BorderRadius.circular(8)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Button / spring feedback', style: TextStyle(fontSize: 13)),
            const SizedBox(height: 4),
            if (error != null) Text(error!, key: const ValueKey('glass-resource-error')) else if (runtime == null) const LinearProgressIndicator(key: ValueKey('glass-resource-loading'))
            else AspectRatio(aspectRatio: viewportRatio, child: ClipRRect(borderRadius: BorderRadius.circular(8),
              child: Stack(fit: StackFit.expand, children: [
                RepaintBoundary(key: backdropKey, child: RawImage(image: background, fit: BoxFit.cover)),
                LayoutBuilder(builder: (context, constraints) {
                  if (lastViewport != constraints.biggest) {
                    lastViewport = constraints.biggest;
                    if (autoBackdrop) refresh.invalidate();
                  }
                  final viewport = constraints.biggest;
                  return FMGlassButtonLayout(key: const ValueKey('glass-live-layout'), runtime: runtime!,
                  componentSize: Size(viewport.width * 248 * widthFactor / 320,
                    viewport.height * 66 * heightFactor / 200),
                  cornerRadius: viewport.width * 28.8 * radiusFactor / 320,
                  parameters: FMParameters(quality: quality, reducedMotion: reduced, animationSpeed: value('animationSpeed', 1),
                    motionIntensity: value('motionIntensity', 1), materialIntensity: value('materialIntensity', 1),
                    highlightIntensity: value('highlightIntensity', 1), ambientIntensity: value('ambientIntensity', 1)),
                  onPressed: enabled ? () => setState(() => taps++) : null,
                  child: Center(child: Text('Press me', style: TextStyle(fontSize: 14, color: enabled ? (dark ? Colors.white : const Color(0xff172337)) : Colors.grey, fontWeight: FontWeight.bold))));
                }),
              ]))),
            const SizedBox(height: 12),
            const Text('SCENE & INTERACTION', style: TextStyle(color: FMPreviewStyle.muted, fontSize: 11, letterSpacing: 1)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              control(dark ? 'Dark' : 'Light', loading || capturing ? null : () => load(theme: !dark)),
              control(liveBackdrop ? 'Refresh backdrop' : 'Capture backdrop', loading || capturing || runtime == null ? null : captureBackdrop),
              control(autoBackdrop ? 'Auto backdrop on' : 'Auto backdrop off', () {
                setState(() => autoBackdrop = !autoBackdrop);
                if (autoBackdrop) refresh.invalidate();
              }),
              control(enabled ? 'Enabled' : 'Disabled', () => setState(() => enabled = !enabled)),
              control(reduced ? 'Reduced motion' : 'Full motion', () => setState(() => reduced = !reduced)),
            ]),
            const SizedBox(height: 12),
            const Text('QUALITY / M2-04', style: TextStyle(color: FMPreviewStyle.muted, fontSize: 11, letterSpacing: 1)),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final tier in FMQuality.values)
                ChoiceChip(label: Text(tier.name), selected: quality == tier,
                  onSelected: (_) => setState(() => quality = tier)),
            ]),
            Text(quality == FMQuality.low ? 'Texture-free fallback' :
              engine.shaderError != null ? 'Shader unavailable / fallback' :
              quality == FMQuality.medium ? 'Reduced optical coefficients' : 'Frozen high-quality optics'),
            const SizedBox(height: 12),
            const Text('GEOMETRY LAB / M2-01', style: TextStyle(color: FMPreviewStyle.muted, fontSize: 11, letterSpacing: 1)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              control('Wide', loading ? null : () => setState(() => viewportRatio = 2.4)),
              control('Baseline', loading ? null : () => setState(() => viewportRatio = 1.6)),
              control('Square', loading ? null : () => setState(() => viewportRatio = 1)),
              control('Tall', loading ? null : () => setState(() => viewportRatio = .8)),
              control('Reset geometry', loading ? null : () => setState(() {
                viewportRatio = 1.6; widthFactor = 1; heightFactor = 1; radiusFactor = 1;
              })),
            ]),
            FMPreviewSlider(label: 'Width scale', value: widthFactor, min: .4, max: 1.2, onChanged: (value) => changeGeometry(value, heightFactor)),
            FMPreviewSlider(label: 'Height scale', value: heightFactor, min: .5, max: 2, onChanged: (value) => changeGeometry(widthFactor, value)),
            FMPreviewSlider(label: 'Corner radius scale', value: radiusFactor, min: 0, max: 2, onChanged: changeRadius),
            const SizedBox(height: 8),
            Text('BASELINE REFERENCE / ${geometry.layoutBounds(FMGlassGeometry.referenceSize).width.toStringAsFixed(0)} × ${geometry.layoutBounds(FMGlassGeometry.referenceSize).height.toStringAsFixed(0)} · R ${geometry.layoutRadius(FMGlassGeometry.referenceSize).toStringAsFixed(1)}',
              style: const TextStyle(color: FMPreviewStyle.muted, fontSize: 11)),
            const SizedBox(height: 12), Text('ACTIVATIONS / $taps', style: const TextStyle(color: Color(0xff91a2b6), fontSize: 11)),
          ])),
        const SizedBox(height: 20),
        const Text('02 / PARAMETER INSPECTOR', style: TextStyle(color: FMPreviewStyle.accent, fontSize: 12, letterSpacing: 1)),
        const SizedBox(height: 10),
        FMParameterInspector(title: 'Motion', parameters: motionControls, values: values,
          enabled: runtime != null && !loading && !capturing, onChanged: changeParameter),
        FMParameterInspector(title: 'Material', parameters: materialControls, values: values,
          enabled: runtime != null && !loading && !capturing, onChanged: changeParameter,
          onChangeEnd: finishParameter),
        control('Reset parameters', runtime == null || loading || capturing ? null : () {
          setState(() => values.clear());
          applyParameters();
          refreshBlur();
        }),
        const SizedBox(height: 24),
        const Text('CONTROLLED SCENE / VISUAL REGRESSION', style: TextStyle(color: Color(0xff91a2b6), fontSize: 10, letterSpacing: 1)),
      ]);
}
