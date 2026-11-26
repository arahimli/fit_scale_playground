import 'package:fit_scale_playground/src/devices.dart';
import 'package:fit_scale_playground/src/sizer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

/// The playground cannot run ScreenUtilInit per pane (one global
/// singleton), so it re-implements the math. This proves the numbers
/// match the real package on every device the page offers.
void main() {
  for (final device in devices) {
    testWidgets('same numbers as flutter_screenutil on ${device.label}', (
      tester,
    ) async {
      tester.view.physicalSize = device.size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      late List<double> real;
      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: designSize,
          builder: (_, _) => MaterialApp(
            home: Builder(
              builder: (context) {
                real = [16.w, 56.h, 12.r, 11.sp, 48.h, 104.h];
                return const SizedBox();
              },
            ),
          ),
        ),
      );
      final s = LinearScreenUtilSizer(device.size);
      final mine = [s.w(16), s.h(56), s.r(12), s.sp(11), s.tap(48), s.h(104)];
      for (var i = 0; i < real.length; i++) {
        expect(mine[i], closeTo(real[i], 1e-9), reason: 'value $i');
      }
    });
  }
}
