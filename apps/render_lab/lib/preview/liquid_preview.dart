import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'preview_shell.dart';

class FMLiquidPreview extends StatefulWidget {
  const FMLiquidPreview({super.key});
  @override
  State<FMLiquidPreview> createState() => _FMLiquidPreviewState();
}
class _FMLiquidPreviewState extends State<FMLiquidPreview> {
  ui.FragmentShader? shader;
  String? error;
  double distance = .42, blend = .16, radius = .19;
  bool dark = true;
  @override
  void initState() {
    super.initState();
    load();
  }
  Future<void> load() async {
    try {
      final program = await ui.FragmentProgram.fromAsset('shaders/liquid_e01.frag');
      if (!mounted) return;
      setState(() => shader = program.fragmentShader());
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    }
  }
  @override
  void dispose() {
    shader?.dispose();
    super.dispose();
  }
  Widget control(String name, double value, double min, double max, ValueChanged<double> change) =>
    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('$name / ${value.toStringAsFixed(2)}'),
      Slider(value: value, min: min, max: max, onChanged: change),
    ]);
  @override
  Widget build(BuildContext context) => FMPreviewShell(
    section: '01 / MATERIAL ENGINE', title: 'Liquid',
    subtitle: 'D06-E01 / IMPLICIT SURFACE EXPERIMENT',
    back: TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('< INDEX')),
    children: [
      if (error != null) Text(error!) else if (shader == null) const LinearProgressIndicator()
      else AspectRatio(aspectRatio: 1.6, child: ColoredBox(
        color: dark ? const Color(0xff101b26) : const Color(0xffe6eef5),
        child: CustomPaint(painter: FMLiquidPainter(shader!, distance, blend, radius, dark)))),
      control('Separation', distance, 0, .85, (v) => setState(() => distance = v)),
      control('Surface blend', blend, .001, .3, (v) => setState(() => blend = v)),
      control('Radius', radius, .1, .24, (v) => setState(() => radius = v)),
      Wrap(spacing: 8, children: [
        OutlinedButton(onPressed: () => setState(() => distance = .15), child: const Text('Merge')),
        OutlinedButton(onPressed: () => setState(() => distance = .75), child: const Text('Separate')),
        OutlinedButton(onPressed: () => setState(() => dark = !dark), child: const Text('Theme')),
        OutlinedButton(onPressed: () => setState(() { distance = .42; blend = .16; radius = .19; dark = true; }), child: const Text('Reset')),
      ]),
      const Text('SDF smooth union / static feasibility only. No fluid simulation or production engine yet.'),
    ]);
}
class FMLiquidPainter extends CustomPainter {
  const FMLiquidPainter(this.shader, this.distance, this.blend, this.radius, this.dark);
  final ui.FragmentShader shader;
  final double distance, blend, radius;
  final bool dark;
  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    shader.setFloat(0,size.width);
    shader.setFloat(1,size.height);
    shader.setFloat(2,distance);
    shader.setFloat(3,blend);
    shader.setFloat(4,radius);
    shader.setFloat(5,dark ? 1 : 0);
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }
  @override
  bool shouldRepaint(covariant FMLiquidPainter oldDelegate) =>
    shader != oldDelegate.shader || distance != oldDelegate.distance ||
    blend != oldDelegate.blend || radius != oldDelegate.radius || dark != oldDelegate.dark;
}
