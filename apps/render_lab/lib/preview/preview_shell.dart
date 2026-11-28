import 'package:flutter/material.dart';
import 'preview_style.dart';

class FMPreviewShell extends StatelessWidget {
  const FMPreviewShell({super.key, required this.section, required this.title,
    required this.subtitle, required this.back, required this.children});
  final String section, title, subtitle;
  final Widget back;
  final List<Widget> children;
  static const version = String.fromEnvironment('FMDS_VERSION', defaultValue: '0.2.0');
  @override
  Widget build(BuildContext context) => Theme(data: FMPreviewStyle.theme(Theme.of(context)), child: Scaffold(
    backgroundColor: const Color(0xff0b1119),
    body: SafeArea(child: Center(child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 960),
      child: ListView(padding: const EdgeInsets.fromLTRB(20,16,20,32), children: [
        Row(children: [back, const Spacer(), const Text('FMDS / v$version',
          style: TextStyle(color: Color(0xff91a2b6), fontSize: 12))]),
        const SizedBox(height: 16), const Divider(color: Color(0xff293746)),
        const SizedBox(height: 16),
        Text(section, style: const TextStyle(color: Color(0xff78e4d0), letterSpacing: 2, fontSize: 11)),
        const SizedBox(height: 8),
        Text(title, style: const TextStyle(fontSize: 38, fontWeight: FontWeight.w700)),
        Text(subtitle, style: const TextStyle(color: Color(0xff91a2b6), fontSize: 11)),
        const SizedBox(height: 24), ...children,
      ]),
    ))),
  ));
}
