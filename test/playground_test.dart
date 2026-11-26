import 'dart:io';

import 'package:fit_scale_playground/main.dart';
import 'package:fit_scale_playground/src/devices.dart';
import 'package:fit_scale_playground/src/pane.dart';
import 'package:fit_scale_playground/src/scanner.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _font(String family, String path) async {
  final bytes = File(path).readAsBytesSync();
  final loader = FontLoader(family)
    ..addFont(Future.value(ByteData.view(bytes.buffer)));
  await loader.load();
}

List<Problem> _problems(WidgetTester tester, Sizing sizing) {
  final pane = tester.widget<DevicePane>(
    find.byWidgetPredicate((w) => w is DevicePane && w.sizing == sizing),
  );
  final state = tester.state(find.byWidget(pane));
  return (state as dynamic).problems as List<Problem>;
}

void main() {
  setUpAll(() async {
    for (final f in ['Regular', 'Medium', 'Bold']) {
      await _font('Roboto', 'assets/fonts/Roboto-$f.ttf');
    }
  });

  // Every device on the page, at the slider's ends and middle: the
  // fit_scale pane must report nothing, the screenutil pane something
  // on the small phones.
  for (var i = 0; i < devices.length; i++) {
    for (final text in [1.0, 1.5, 2.0]) {
      // macOS too: in a browser on a Mac, fit_scale's default tap floor
      // would be 44 px; the page pins it to 48.
      testWidgets(
        '${devices[i].label} text x$text',
        variant: TargetPlatformVariant({
          TargetPlatform.android,
          TargetPlatform.macOS,
        }),
        (tester) async {
          tester.view.physicalSize = const Size(1600, 1200);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          // The screenutil pane overflows on purpose; Flutter reports that
          // as an error in debug builds. The pane counts it instead.
          final previous = FlutterError.onError;
          FlutterError.onError = (details) {
            if (!details.exceptionAsString().contains('overflowed')) {
              previous?.call(details);
            }
          };
          addTearDown(() => FlutterError.onError = previous);
          await tester.pumpWidget(
            PlaygroundApp(
              initial: PlaygroundState(device: i, text: text),
            ),
          );
          await tester.pumpAndSettle();
          await tester.pump();

          final fit = _problems(tester, Sizing.fitScale);
          final su = _problems(tester, Sizing.screenutil);
          // ignore: avoid_print
          print(
            '${devices[i].label} x$text  screenutil ${su.length} '
            '${su.map((p) => p.kind.name).toSet()}  fit_scale ${fit.length} '
            '${fit.map((p) => p.message).toList()}',
          );
          expect(fit, isEmpty);
          if (devices[i].size.width <= 360) expect(su, isNotEmpty);
        },
      );
    }
  }
}
