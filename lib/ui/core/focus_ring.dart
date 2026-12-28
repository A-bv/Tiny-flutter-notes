import 'package:flutter/material.dart';

/// Draws a clear outline around [child] while it (or anything inside it) holds
/// keyboard focus, and nothing otherwise.
///
/// Filled buttons carry their own colour, so an outline drawn on their edge
/// would touch the fill and blend in. [FocusRing] draws the outline on an outer
/// box and pads the [child] inward from it, leaving a gap of background between
/// the two. The outline therefore sits on the background on both sides and
/// clears the 3:1 non-text contrast minimum (WCAG 1.4.11). The padding is
/// always reserved, so nothing shifts when focus arrives — only the outline's
/// colour changes.
class FocusRing extends StatefulWidget {
  /// Wraps [child] with a focus outline.
  const FocusRing({required this.child, super.key});

  /// The control to outline; usually a filled button.
  final Widget child;

  @override
  State<FocusRing> createState() => _FocusRingState();
}

class _FocusRingState extends State<FocusRing> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final onSurface = Theme.of(context).colorScheme.onSurface;
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onFocusChange: (hasFocus) => setState(() => _focused = hasFocus),
      child: DecoratedBox(
        decoration: ShapeDecoration(
          shape: StadiumBorder(
            side: BorderSide(
              color: _focused ? onSurface : Colors.transparent,
              width: 2,
            ),
          ),
        ),
        // 2px for the outline, then a 2px gap of background before the control,
        // so the outline never touches the fill. The space is always kept, so
        // focus changes only the colour and nothing moves.
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: widget.child,
        ),
      ),
    );
  }
}
