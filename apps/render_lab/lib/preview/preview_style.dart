import 'package:flutter/material.dart';

class FMPreviewStyle {
  static const surface = Color(0xff101b26);
  static const border = Color(0xff293746);
  static const muted = Color(0xff91a2b6);
  static const accent = Color(0xff78e4d0);
  static ThemeData theme(ThemeData base) => base.copyWith(
    dividerColor: Colors.transparent,
    sliderTheme: base.sliderTheme.copyWith(
      trackHeight: 3, activeTrackColor: accent,
      inactiveTrackColor: border, thumbColor: accent,
      overlayColor: const Color(0x2278e4d0),
      activeTickMarkColor: Colors.transparent,
      inactiveTickMarkColor: Colors.transparent,
      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
      tickMarkShape: const RoundSliderTickMarkShape(tickMarkRadius: 0),
    ),
  );
}

class FMPreviewSlider extends StatelessWidget {
  const FMPreviewSlider({super.key, required this.label, required this.value,
    required this.min, required this.max, required this.onChanged,
    this.divisions, this.onChangeEnd});
  final String label;
  final double value, min, max;
  final int? divisions;
  final ValueChanged<double>? onChanged, onChangeEnd;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Column(children: [
      Row(children: [
        Expanded(child: Text(label, style: const TextStyle(fontSize: 13))),
        Text(value.toStringAsFixed(2), style: const TextStyle(color: FMPreviewStyle.accent, fontSize: 12)),
      ]),
      Slider(value: value, min: min, max: max, divisions: divisions,
        onChanged: onChanged, onChangeEnd: onChangeEnd),
    ]),
  );
}
