import 'dart:math';

import 'package:flutter/material.dart';

/// The Clayox sign, drawn so that it is sharp at every size.
class LogoMark extends StatelessWidget {
  const LogoMark({this.size = 28, super.key});

  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(size: Size.square(size), painter: const _LogoPainter()),
  );
}

class _LogoPainter extends CustomPainter {
  const _LogoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.width / 24;
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(6 * unit)),
      Paint()..color = const Color(0xFF0B6BCB),
    );
    // A "C": a circle that is open at the right.
    canvas.drawArc(
      Rect.fromCircle(center: size.center(Offset.zero), radius: 5.4 * unit),
      pi / 4,
      pi * 3 / 2,
      false,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6 * unit
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_LogoPainter oldDelegate) => false;
}

/// A person's initials in a circle. The name itself is always beside it.
class Initials extends StatelessWidget {
  const Initials(this.name, {super.key});

  final String name;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final words = name.trim().split(RegExp(r'\s+'));
    final letters = [
      words.first,
      if (words.length > 1) words.last,
    ].map((word) => word.characters.take(1).string).join().toUpperCase();
    return ExcludeSemantics(
      child: CircleAvatar(
        radius: 22,
        backgroundColor: colors.secondaryContainer,
        child: Text(
          letters,
          textScaler: TextScaler.noScaling, // the circle does not grow
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: colors.onSecondaryContainer,
          ),
        ),
      ),
    );
  }
}
