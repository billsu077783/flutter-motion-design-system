import 'dart:ui' as ui;
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'engine.dart';
import 'runtime.dart';
import 'glass_engine.dart';
import 'scene_texture.dart';
import 'fm_button.dart';

class FMButtonPreview extends StatefulWidget {
  const FMButtonPreview({super.key});
  @override
  State<FMButtonPreview> createState() => _FMButtonPreviewState();
}

class _FMButtonPreviewState extends State<FMButtonPreview> with TickerProviderStateMixin {
  final engine = FMGlassEngine();
  FMComponentRuntime? runtime;
  ui.Image? background;
  String? error;
  int taps = 0;
  bool enabled = true, reduced = false, dark = false, loading = false;
  FMSceneTextures? textures;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    if (loading) return;
    setState(() { loading = true; error = null; });
    final mode = dark;
    ui.Image? scene, soft, environment;
    FMComponentRuntime? next;
    try {
      await engine.initialize();
      if (!mounted) return;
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
      soft = await fmBlurTexture(scene, math.sqrt(25 + .08*.08*81)*3.2);
      final rec = ui.PictureRecorder();
      final c = Canvas(rec);
      c.drawRect(const Rect.fromLTWH(0, 0, 256, 256), Paint()..shader = ui.Gradient.linear(
        Offset.zero, const Offset(0, 256), const [Color(0xffe8f3ff), Color(0xff849bb8), Color(0xffdbe8fa)]));
      for (final box in [const Rect.fromLTWH(12,18,232,38), const Rect.fromLTWH(180,72,42,150), const Rect.fromLTWH(20,208,170,24)]) {
        c.drawRRect(RRect.fromRectAndRadius(box, const Radius.circular(12)), Paint()..color = const Color(0xfff9fcff)..maskFilter = const MaskFilter.blur(BlurStyle.normal,7));
      }
      final pic = rec.endRecording();
      try { environment = await pic.toImage(256, 256); } finally { pic.dispose(); }
      if (!mounted) return;
      final sceneImage = scene;
      final softImage = soft;
      final environmentImage = environment;
      final previousTextures = textures;
      final previousBackground = background;
      final owned = FMSceneTextures(sceneImage, softImage, environmentImage);
      textures = owned;
      try {
        if (runtime == null) {
          next = FMComponentRuntime(kind: FMComponentKind.button, engine: engine, vsync: this,
            configureRenderer: (renderer) {
              final current = textures;
              if (renderer is FMGlassRenderer && current != null) {
                renderer.setScene(current.scene, current.soft, current.environment, dark: dark);
              }
            });
        } else {
          runtime!.refreshResources();
        }
      } catch (_) {
        textures = previousTextures;
        owned.dispose();
        rethrow;
      }
      setState(() {
        runtime = next ?? runtime;
        background = sceneImage.clone();
      });
      next = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        previousBackground?.dispose();
        previousTextures?.dispose();
      });
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      next?.dispose();
      scene?.dispose();
      soft?.dispose();
      environment?.dispose();
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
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
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xff0b1119),
    body: SafeArea(child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 960),
      child: ListView(padding: const EdgeInsets.fromLTRB(20,16,20,32), children: [
        Row(children: [control('< INDEX', () => Navigator.of(context).maybePop()), const Spacer(),
          const Text('FMDS / v0.2.0', style: TextStyle(color: Color(0xff91a2b6), fontSize: 12))]),
        const SizedBox(height: 16), const Divider(color: Color(0xff293746)), const SizedBox(height: 16),
        const Text('02 / COMPONENT PREVIEW', style: TextStyle(color: Color(0xff78e4d0), letterSpacing: 2, fontSize: 11)),
        const SizedBox(height: 8),
        const Text('Button', style: TextStyle(fontSize: 38, fontWeight: FontWeight.w700)),
        const Text('GLASS 1.0 / OPTICAL BASELINE 0.4.11', style: TextStyle(color: Color(0xff91a2b6), fontSize: 11)),
        const SizedBox(height: 24),
        const Text('01 / LIVE COMPONENT', style: TextStyle(color: Color(0xff78e4d0), fontSize: 12)),
        const SizedBox(height: 10),
        Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: const Color(0xff101b26),
          border: Border.all(color: const Color(0xff293746)), borderRadius: BorderRadius.circular(8)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Button / spring feedback', style: TextStyle(fontSize: 13)),
            const SizedBox(height: 4),
            if (error != null) Text(error!) else if (runtime == null) const LinearProgressIndicator()
            else AspectRatio(aspectRatio: 1.6, child: ClipRRect(borderRadius: BorderRadius.circular(8),
              child: Stack(fit: StackFit.expand, children: [
                RawImage(image: background, fit: BoxFit.fill),
                LayoutBuilder(builder: (context, constraints) => FMButton(runtime: runtime!,
                  interactionInsets: EdgeInsets.symmetric(horizontal: constraints.maxWidth * 36 / 320, vertical: constraints.maxHeight * 67 / 200),
                  parameters: FMParameters(reducedMotion: reduced),
                  onPressed: enabled ? () => setState(() => taps++) : null,
                  child: Center(child: Text('Press me', style: TextStyle(fontSize: 14, color: enabled ? (dark ? Colors.white : const Color(0xff172337)) : Colors.grey, fontWeight: FontWeight.bold))))),
              ]))),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: [
              control(dark ? 'Dark' : 'Light', loading ? null : () { setState(() => dark = !dark); load(); }),
              control(enabled ? 'Enabled' : 'Disabled', () => setState(() => enabled = !enabled)),
              control(reduced ? 'Reduced motion' : 'Full motion', () => setState(() => reduced = !reduced)),
            ]),
            const SizedBox(height: 12), Text('ACTIVATIONS / $taps', style: const TextStyle(color: Color(0xff91a2b6), fontSize: 11)),
          ])),
        const SizedBox(height: 24),
        const Text('CONTROLLED SCENE / VISUAL REGRESSION', style: TextStyle(color: Color(0xff91a2b6), fontSize: 10, letterSpacing: 1)),
      ])))));
}
