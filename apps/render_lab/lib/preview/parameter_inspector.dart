import 'package:flutter/material.dart';
import 'preview_chevron.dart';
import 'preview_style.dart';

/// Preview-only descriptor; independent of any material engine.
class FMNumericParameter {
  const FMNumericParameter(this.id, this.label, this.min, this.max, this.initial, this.steps);
  final String id, label;
  final double min, max, initial;
  final int steps;
}

class FMParameterInspector extends StatefulWidget {
  const FMParameterInspector({super.key, required this.title, required this.parameters,
    required this.values, required this.onChanged, this.onChangeEnd, this.enabled = true});
  final String title;
  final List<FMNumericParameter> parameters;
  final Map<String, double> values;
  final void Function(String, double) onChanged;
  final void Function(String, double)? onChangeEnd;
  final bool enabled;

  @override
  State<FMParameterInspector> createState() => _FMParameterInspectorState();
}

class _FMParameterInspectorState extends State<FMParameterInspector> {
  bool expanded = false;
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    decoration: BoxDecoration(color: FMPreviewStyle.surface, border: Border.all(color: FMPreviewStyle.border), borderRadius: BorderRadius.circular(12)),
    child: ExpansionTile(
    shape: const Border(), collapsedShape: const Border(),
    tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
    onExpansionChanged: (value) => setState(() => expanded = value),
    trailing: AnimatedRotation(turns: expanded ? .5 : 0, duration: const Duration(milliseconds: 180), child: const FMPreviewChevron()),
    title: Text(widget.title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
    subtitle: Text('${widget.parameters.length} parameters', style: const TextStyle(fontSize: 11, color: FMPreviewStyle.muted)),
    children: [
      for (final parameter in widget.parameters)
        FMPreviewSlider(label: parameter.label, min: parameter.min, max: parameter.max,
          divisions: parameter.steps, value: widget.values[parameter.id] ?? parameter.initial,
          onChanged: widget.enabled ? (value) => widget.onChanged(parameter.id, value) : null,
          onChangeEnd: widget.enabled && widget.onChangeEnd != null ? (value) => widget.onChangeEnd!(parameter.id, value) : null),
    ],
  ));
}
