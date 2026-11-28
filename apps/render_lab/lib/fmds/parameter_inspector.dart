import 'package:flutter/material.dart';

/// Preview-only descriptor; independent of any material engine.
class FMNumericParameter {
  const FMNumericParameter(this.id, this.label, this.min, this.max, this.initial, this.steps);
  final String id, label;
  final double min, max, initial;
  final int steps;
}

class FMParameterInspector extends StatelessWidget {
  const FMParameterInspector({super.key, required this.title, required this.parameters,
    required this.values, required this.onChanged, this.onChangeEnd, this.enabled = true});
  final String title;
  final List<FMNumericParameter> parameters;
  final Map<String, double> values;
  final void Function(String, double) onChanged;
  final void Function(String, double)? onChangeEnd;
  final bool enabled;

  @override
  Widget build(BuildContext context) => ExpansionTile(
    title: Text(title),
    children: [
      for (final parameter in parameters) ...[
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(parameter.label),
          Text((values[parameter.id] ?? parameter.initial).toStringAsFixed(2)),
        ]),
        Slider(min: parameter.min, max: parameter.max, divisions: parameter.steps,
          value: values[parameter.id] ?? parameter.initial,
          onChanged: enabled ? (value) => onChanged(parameter.id, value) : null,
          onChangeEnd: enabled && onChangeEnd != null ? (value) => onChangeEnd!(parameter.id, value) : null),
      ],
    ],
  );
}
