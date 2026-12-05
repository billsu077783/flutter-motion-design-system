import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';
import 'component_surface.dart';
import 'engine.dart';
import 'runtime.dart';

/// First interaction component. Host supplies an initialized runtime and size.
class FMButton extends StatefulWidget {
  const FMButton({super.key, required this.runtime, required this.child,
    required this.onPressed, this.parameters = const FMParameters(), this.interactionInsets = EdgeInsets.zero, this.interactionRadius, this.configureLayout});
  final FMComponentRuntime runtime;
  final Widget child;
  final VoidCallback? onPressed;
  final FMParameters parameters;
  /// Insets separating the material canvas from the interactive content.
  final EdgeInsets interactionInsets;
  final double? interactionRadius;
  final void Function(FMComponentRenderer, Size)? configureLayout;

  @override
  State<FMButton> createState() => _FMButtonState();
}

class _FMButtonState extends State<FMButton> {
  bool _pressed = false, _hovered = false, _focused = false;
  bool get _enabled => widget.onPressed != null;

  void _sync() {
    widget.runtime.update(FMComponentState(
      pressed: _pressed && _enabled, hovered: _hovered,
      focused: _focused, enabled: _enabled), widget.parameters);
  }

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(covariant FMButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_enabled) _pressed = false;
    _sync();
  }

  void _press(bool value) {
    _pressed = value;
    _sync();
  }

  @override
  Widget build(BuildContext context) {
    final interactive = Semantics(button: true, enabled: _enabled, onTap: widget.onPressed,
      child: FocusableActionDetector(
      enabled: _enabled,
      onFocusChange: (value) { _focused = value; _sync(); },
      onShowHoverHighlight: (value) { _hovered = value; _sync(); },
      shortcuts: const <ShortcutActivator, Intent>{
        SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
        SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
      },
      actions: <Type, Action<Intent>>{
        ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) {
          widget.onPressed?.call();
          return null;
        }),
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTapDown: _enabled ? (_) => _press(true) : null,
        onTapUp: _enabled ? (_) => _press(false) : null,
        onTapCancel: _enabled ? () => _press(false) : null,
        onTap: widget.onPressed,
        child: widget.child,
      ),
    ),
    );
    return FMComponentSurface(runtime: widget.runtime, configureLayout: widget.configureLayout,
      child: Padding(padding: widget.interactionInsets,
        child: widget.interactionRadius == null ? interactive : ClipRRect(
          borderRadius: BorderRadius.circular(widget.interactionRadius!), child: interactive)));
  }
}
