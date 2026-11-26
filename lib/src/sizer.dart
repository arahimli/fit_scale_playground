import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Design frame every value in the demo screen is written against.
const designSize = Size(360, 690);

/// One layout, different ways of turning design numbers into real ones.
abstract class Sizer {
  String get name;
  double w(double v);
  double h(double v);
  double r(double v);
  double sp(double v);

  /// Height for an interactive control (button, tile).
  double tap(double v);

  /// A box that has a design height and holds text.
  Widget box({
    required double height,
    bool interactive = false,
    required Widget child,
  });
}

/// flutter_screenutil's math, computed for one screen.
///
/// flutter_screenutil keeps its scale in a global singleton, so two
/// panes of different sizes cannot both use `ScreenUtilInit` on one
/// page. This class applies the same formulas per pane, with the
/// package defaults (`minTextAdapt: false`, `splitScreenMode: false`):
///
/// * `.w`  = v × width / 360
/// * `.h`  = v × height / 690
/// * `.r`  = v × min(width / 360, height / 690)
/// * `.sp` = v × width / 360
///
/// The screen is written the way screenutil's README shows: width `.w`,
/// height `.h`, fonts `.sp`, fixed heights via `SizedBox(height: x.h)`.
/// `test/linear_screenutil_test.dart` checks these numbers against the
/// real package.
class LinearScreenUtilSizer implements Sizer {
  LinearScreenUtilSizer(Size screen)
    : _sw = screen.width / designSize.width,
      _sh = screen.height / designSize.height;

  final double _sw;
  final double _sh;

  @override
  String get name => 'flutter_screenutil';
  @override
  double w(double v) => v * _sw;
  @override
  double h(double v) => v * _sh;
  @override
  double r(double v) => v * math.min(_sw, _sh);
  @override
  double sp(double v) => v * _sw;
  @override
  double tap(double v) => h(v);
  @override
  Widget box({
    required double height,
    bool interactive = false,
    required Widget child,
  }) => SizedBox(height: h(height), child: child);
}
