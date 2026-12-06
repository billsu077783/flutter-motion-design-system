import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'preview_shell.dart';
import 'liquid_material.dart';
import 'liquid_material_painter.dart';
import 'liquid_preview.dart';
import 'liquid_optics_preview.dart';

class FMLiquidMaterialPreview extends StatefulWidget {
  const FMLiquidMaterialPreview({super.key});
  @override
  State<FMLiquidMaterialPreview> createState() => _FMLiquidMaterialPreviewState();
}
class _FMLiquidMaterialPreviewState extends State<FMLiquidMaterialPreview> {
  ui.FragmentShader? shader, baseline;
  FMLiquidMaterial material = FMLiquidMaterial.reference;
  String preset = 'Reference';
  bool compare = false;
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
      final program = await ui.FragmentProgram.fromAsset('shaders/liquid_e02.frag');
      final reference = await ui.FragmentProgram.fromAsset('shaders/liquid_e01.frag');
      if (!mounted) return;
      setState(() { shader = program.fragmentShader(); baseline = reference.fragmentShader(); });
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    }
  }
  @override
  void dispose() {
    shader?.dispose();
    baseline?.dispose();
    super.dispose();
  }
  Widget control(String name, double value, double min, double max, ValueChanged<double> change) =>
    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('$name / ${value.toStringAsFixed(2)}'),
      Slider(value: value, min: min, max: max, onChanged: change),
    ]);
  void edit(FMLiquidMaterial next) => setState(() { material=next; preset='Custom'; });
  Widget surface(CustomPainter painter) => AspectRatio(aspectRatio: 1.6, child: ColoredBox(color: dark ? const Color(0xff101b26) : const Color(0xffe6eef5), child: CustomPaint(painter:painter)));
  @override
  Widget build(BuildContext context) => FMPreviewShell(
    section: '01 / MATERIAL ENGINE', title: 'Liquid',
    subtitle: 'D06-E02 / MATERIAL MODEL & PRESETS',
    back: TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('< INDEX')),
    children: [
      FilledButton(onPressed:()=>Navigator.of(context).push(MaterialPageRoute<void>(
        builder:(_)=>const FMLiquidOpticsPreview())),
        child:const Text('Open live Liquid Optics / A-B comparison')),
      const SizedBox(height:12),
      if (error != null) Text(error!) else if (shader == null) const LinearProgressIndicator()
      else surface(FMLiquidMaterialPainter(shader!,distance,blend,radius,dark,material)),
      if (compare && baseline != null) ...[const Text('E01 / Frozen reference'), surface(FMLiquidPainter(baseline!,distance,blend,radius,dark))],
      control('Separation', distance, 0, .85, (v) => setState(() => distance = v)),
      control('Surface blend', blend, .001, .3, (v) => setState(() => blend = v)),
      control('Radius', radius, .1, .24, (v) => setState(() => radius = v)),
      Wrap(spacing: 8, children: [
        OutlinedButton(onPressed: () => setState(() => distance = .15), child: const Text('Merge')),
        OutlinedButton(onPressed: () => setState(() => distance = .75), child: const Text('Separate')),
        OutlinedButton(onPressed: () => setState(() => dark = !dark), child: const Text('Theme')),
        OutlinedButton(onPressed: () => setState(() { distance = .42; blend = .16; radius = .19; dark = true; material=FMLiquidMaterial.reference; preset='Reference'; compare=false; }), child: const Text('Reset')),
      ]),
      const SizedBox(height: 16),
      const Text('MATERIAL / REFERENCE PRESETS'),
      Wrap(spacing:8,runSpacing:8,children:[
        for(final entry in FMLiquidMaterial.presets.entries)
          ChoiceChip(label:Text(entry.key),selected:preset==entry.key,
            onSelected:(_)=>setState((){preset=entry.key;material=entry.value;})),
        FilterChip(label:const Text('Compare E01'),selected:compare,
          onSelected:(v)=>setState(()=>compare=v)),
        TextButton(onPressed:()=>Navigator.of(context).push(MaterialPageRoute<void>(
          builder:(_)=>const FMLiquidPreview())),child:const Text('Open frozen E01')),
      ]),
      control('Rim intensity',material.rim,0,2,(v)=>edit(material.copyWith(rim:v))),
      control('Rim falloff',material.falloff,10,80,(v)=>edit(material.copyWith(falloff:v))),
      control('Body highlight',material.highlight,0,2,(v)=>edit(material.copyWith(highlight:v))),
      control('Opacity',material.opacity,0,1,(v)=>edit(material.copyWith(opacity:v))),
      const Text('Artistic SDF material controls. No fluid simulation, scene refraction or production engine yet.'),
    ]);
}
