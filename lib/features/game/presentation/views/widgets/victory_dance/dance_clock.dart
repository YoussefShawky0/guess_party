import 'dart:math' as math;

/// One turn of the dance as drawn: 24 frames of 70 ms.
const danceLoop = Duration(milliseconds: 1680);
const danceLoops = 3;
const danceDuration = Duration(milliseconds: 1680 * danceLoops);

/// Where in one turn the dance is, 0 to 1, for the progress of the whole
/// dance. Both ends are the still pose, so the dance rests where it began.
double dancePhase(double progress) =>
    progress >= 1 ? 0 : (progress * danceLoops) % 1;

/// `sin(2π (t·k + p))` of the drawing.
double danceSin(double phase, [double k = 1, double p = 0]) =>
    math.sin(2 * math.pi * (phase * k + p));
