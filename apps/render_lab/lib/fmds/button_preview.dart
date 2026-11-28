import 'dart:ui' as ui;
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
  bool enabled = true, reduced = false;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    ui.Image? scene, soft, environment;
    FMComponentRuntime? next;
    try {
      await engine.initialize();
      if (!mounted) return;
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      const colors = [Color(0xffe6b9ae), Color(0xff829fc9), Color(0xffc4b5e4), Color(0xff85bdb8)];
      for (var i = 0; i < 8; i++) {
        canvas.drawRect(Rect.fromLTWH(i * 60.0, 0, 60, 144), Paint()..color = colors[i % 4]);
      }
      canvas.drawCircle(const Offset(160, 72), 54, Paint()..color = const Color(0xff344968));
      final picture = recorder.endRecording();
      try { scene = await picture.toImage(480, 144); } finally { picture.dispose(); }
      soft = await fmBlurTexture(scene, 10);
      final rec = ui.PictureRecorder();
      final c = Canvas(rec);
      c.drawRect(const Rect.fromLTWH(0, 0, 256, 256), Paint()..shader = ui.Gradient.linear(
        Offset.zero, const Offset(0, 256), const [Color(0xffe8f3ff), Color(0xff849bb8), Color(0xffdbe8fa)]));
      final pic = rec.endRecording();
      try { environment = await pic.toImage(256, 256); } finally { pic.dispose(); }
      if (!mounted) return;
      final sceneImage = scene;
      final softImage = soft;
      final environmentImage = environment;
      next = FMComponentRuntime(kind: FMComponentKind.button, engine: engine, vsync: this,
        configureRenderer: (renderer) {
          if (renderer is FMGlassRenderer) renderer.setScene(sceneImage, softImage, environmentImage);
        });
      setState(() { runtime = next; background = sceneImage.clone(); });
      next = null;
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      next?.dispose();
      scene?.dispose();
      soft?.dispose();
      environment?.dispose();
    }
  }

  @override
  void dispose() {
    runtime?.dispose();
    background?.dispose();
    engine.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xff0b1119),
    appBar: AppBar(title: const Text('FMButton / Glass')),
    body: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 720),
      child: ListView(padding: const EdgeInsets.all(20), children: [
        const Text('02 / COMPONENT PREVIEW', style: TextStyle(color: Color(0xff78e4d0), letterSpacing: 2)),
        const SizedBox(height: 12),
        const Text('Button', style: TextStyle(fontSize: 36, fontWeight: FontWeight.bold)),
        const Text('GLASS 1.0 / CONTROLLED BACKDROP / LIVE RUNTIME'),
        const SizedBox(height: 24),
        if (error != null) Text(error!) else if (runtime == null) const LinearProgressIndicator()
        else Center(child: SizedBox(width: 240, height: 72, child: Stack(fit: StackFit.expand, children: [
          RawImage(image: background, fit: BoxFit.fill),
          FMButton(runtime: runtime!, parameters: FMParameters(reducedMotion: reduced),
            onPressed: enabled ? () => setState(() => taps++) : null,
            child: Center(child: Text('Press me', style: TextStyle(color: enabled ? const Color(0xff172337) : Colors.grey, fontWeight: FontWeight.bold)))),
        ]))),
        const SizedBox(height: 20),
        Text('ACTIVATIONS / $taps'),
        SwitchListTile(title: const Text('Enabled'), value: enabled, onChanged: (v) => setState(() => enabled = v)),
        SwitchListTile(title: const Text('Reduced motion'), value: reduced, onChanged: (v) => setState(() => reduced = v)),
        const Text('Press and hold, release, or use Tab and Enter. Background is a controlled texture, not live screen capture.'),
      ]))));
}
