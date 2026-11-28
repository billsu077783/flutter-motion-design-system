import 'package:flutter/material.dart';
import 'preview_chevron.dart';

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
  Widget build(BuildContext context) => ExpansionTile(
    onExpansionChanged: (value) => setState(() => expanded = value),
    trailing: AnimatedRotation(turns: expanded ? .5 : 0, duration: const Duration(milliseconds: 180), child: const FMPreviewChevron()),
    title: Text(widget.title),
    children: [
      for (final parameter in widget.parameters) ...[
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(parameter.label),
          Text((widget.values[parameter.id] ?? parameter.initial).toStringAsFixed(2)),
        ]),
        Slider(min: parameter.min, max: parameter.max, divisions: parameter.steps,
          value: widget.values[parameter.id] ?? parameter.initial,
          onChanged: widget.enabled ? (value) => widget.onChanged(parameter.id, value) : null,
          onChangeEnd: widget.enabled && widget.onChangeEnd != null ? (value) => widget.onChangeEnd!(parameter.id, value) : null),
      ],
    ],
  );
}
