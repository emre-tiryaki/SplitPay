import 'package:flutter/material.dart';

import 'theme.dart';

/// The bill on the table: paper with a torn lower edge.
///
/// Reserved for showing the account itself. Everything else is a flat list.
class Slip extends StatelessWidget {
  const Slip({super.key, required this.children, this.title});

  final String? title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => PhysicalShape(
    clipper: const _TornEdge(),
    color: context.split.paper,
    elevation: 3,
    shadowColor: Colors.black54,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 20 + _TornEdge.depth),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title case final title?) ...[
            Text(title, style: context.text.titleLarge),
            const SizedBox(height: 12),
          ],
          ...children,
        ],
      ),
    ),
  );
}

class _TornEdge extends CustomClipper<Path> {
  const _TornEdge();

  static const depth = 7.0;
  static const _toothWidth = 13.0;

  @override
  Path getClip(Size size) {
    final teeth = (size.width / _toothWidth).round().clamp(1, 1000);
    final step = size.width / teeth;
    final path = Path()
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height - depth);
    for (var i = teeth; i > 0; i--) {
      path
        ..lineTo((i - .5) * step, size.height)
        ..lineTo((i - 1) * step, size.height - depth);
    }
    return path..close();
  }

  @override
  bool shouldReclip(_TornEdge oldClipper) => false;
}

/// A bill line: label, dotted leader, value.
class SlipRow extends StatelessWidget {
  const SlipRow(this.label, this.value, {super.key, this.strong = false, this.valueColor, this.leading});

  final String label;
  final String value;
  final bool strong;
  final Color? valueColor;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final style = strong ? context.text.titleMedium : context.text.bodyMedium;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: [
            if (leading case final leading?) ...[leading, const SizedBox(width: 10)],
            Expanded(
              child: CustomPaint(
                painter: _Leader(context.scheme.outlineVariant),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: ColoredBox(
                    color: context.split.paper,
                    child: Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: Text(label, style: style),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            Text(
              value,
              style: style?.copyWith(color: valueColor, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

class _Leader extends CustomPainter {
  const _Leader(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    for (var x = size.width - 2; x > 0; x -= 6) {
      canvas.drawCircle(Offset(x, size.height - 7), 1, paint);
    }
  }

  @override
  bool shouldRepaint(_Leader oldDelegate) => oldDelegate.color != color;
}

/// The line above a total.
class SlipRule extends StatelessWidget {
  const SlipRule({super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Divider(color: context.scheme.onSurface, thickness: 1.5),
  );
}
