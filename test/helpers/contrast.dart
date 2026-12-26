import 'dart:math' as math;

import 'package:flutter/painting.dart';

double _channel(double value) => value <= .03928
    ? value / 12.92
    : math.pow((value + .055) / 1.055, 2.4).toDouble();

double _luminance(Color c) =>
    .2126 * _channel(c.r) + .7152 * _channel(c.g) + .0722 * _channel(c.b);

/// WCAG contrast ratio of two opaque colours.
double contrastOf(Color a, Color b) {
  final high = math.max(_luminance(a), _luminance(b));
  final low = math.min(_luminance(a), _luminance(b));
  return (high + .05) / (low + .05);
}

/// [top] painted over the opaque [bottom].
Color over(Color top, Color bottom) => Color.alphaBlend(top, bottom);
