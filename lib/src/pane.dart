import 'dart:ui' as ui;

import 'package:fit_scale/fit_scale.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'demo_screen.dart';
import 'devices.dart';
import 'fit_scale_screen.dart';
import 'scanner.dart';
import 'sizer.dart';

/// Space a pane needs around its device frame, for the page to size it.
abstract class PaneChrome {
  static const header = 44.0;
  static const counts = 96.0;
  static const bezel = 8.0;
  static const minWidth = 248.0;
}

enum Sizing { screenutil, fitScale }

/// fit_scale's tap target floor defaults to 44 px on Apple platforms
/// and 48 px elsewhere. The browser reports the visitor's OS, so the
/// page fixes it at 48 px, the same bar the problem count uses.
const fitConfig = FitScaleConfig(designSize: designSize, minTapTarget: minTap);

/// One device frame: the order screen drawn at the device's own size
/// with its own MediaQuery, scaled down by [scale] to fit the page,
/// with the problems found in it listed underneath.
class DevicePane extends StatefulWidget {
  const DevicePane({
    super.key,
    required this.sizing,
    required this.device,
    required this.textScale,
    required this.foldHalfOpen,
    required this.scale,
    this.debugOverlay = false,
  });

  final Sizing sizing;
  final Device device;
  final double textScale;
  final bool foldHalfOpen;
  final double scale;

  /// Wrap the fit_scale pane in FitDebugOverlay.
  final bool debugOverlay;

  @override
  State<DevicePane> createState() => _DevicePaneState();
}

class _DevicePaneState extends State<DevicePane> {
  final _screenKey = GlobalKey();
  List<Problem> _problems = const [];

  /// Where the screen's top-left corner is on the page, and the fold in
  /// page coordinates; both change when the page is resized or scrolled.
  Offset _origin = Offset.zero;
  Rect? _globalFold;
  bool _scanScheduled = false;

  /// What the last scan found; read by the tests.
  List<Problem> get problems => _problems;

  @override
  void dispose() {
    _scanScheduled = false;
    super.dispose();
  }

  void _scheduleScan() {
    if (_scanScheduled) return;
    _scanScheduled = true;
    // Runs after the next frame and re-arms itself; it never asks for a
    // frame, so an idle page costs nothing.
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _scanScheduled = false;
      if (!mounted) return;
      _scan();
      _scheduleScan();
    });
  }

  void _scan() {
    final ctx = _screenKey.currentContext;
    final box = ctx?.findRenderObject();
    if (ctx == null || box is! RenderBox || !box.hasSize) return;
    final origin = box.localToGlobal(Offset.zero);
    final fold = widget.device.fold;
    final globalFold = fold == null
        ? null
        : MatrixUtils.transformRect(box.getTransformTo(null), fold);
    final problems = scanPane(ctx, fold: _foldActive ? fold : null);
    final changed =
        origin != _origin ||
        globalFold != _globalFold ||
        !_sameProblems(problems, _problems);
    if (changed) {
      setState(() {
        _origin = origin;
        _globalFold = globalFold;
        _problems = problems;
      });
    }
  }

  bool get _foldActive => widget.device.fold != null;

  List<ui.DisplayFeature> _features(Rect? bounds) => [
    if (bounds != null)
      ui.DisplayFeature(
        bounds: bounds,
        type: ui.DisplayFeatureType.fold,
        state: widget.foldHalfOpen
            ? ui.DisplayFeatureState.postureHalfOpened
            : ui.DisplayFeatureState.postureFlat,
      ),
  ];

  @override
  Widget build(BuildContext context) {
    _scheduleScan();
    final device = widget.device;
    final size = device.size;
    final scale = widget.scale;
    final isFit = widget.sizing == Sizing.fitScale;
    final overlay = isFit && widget.debugOverlay;
    final page = MediaQuery.of(context);
    final textScaler = TextScaler.linear(widget.textScale);

    // A real app gets display features in screen coordinates. The pane
    // sits somewhere on the page, so the fold is shifted by the pane's
    // page position; FitHingeLayout subtracts that position again.
    final inner = page.copyWith(
      size: size,
      textScaler: textScaler,
      padding: EdgeInsets.zero,
      viewPadding: EdgeInsets.zero,
      viewInsets: EdgeInsets.zero,
      displayFeatures: _features(device.fold?.shift(_origin)),
    );

    final Widget screen = isFit
        ? const FitScaleScope(
            config: fitConfig,
            child: FitScaleDemoScreen(
              fitAvatarText: true,
              adaptive: true,
              hingeAware: true,
            ),
          )
        : DemoScreen(s: LinearScreenUtilSizer(size));

    Widget scaled = SizedBox(
      width: size.width * scale,
      height: size.height * scale,
      child: FittedBox(
        child: SizedBox.fromSize(
          key: _screenKey,
          size: size,
          child: MediaQuery(
            data: inner,
            child: ClipRect(child: screen),
          ),
        ),
      ),
    );

    if (device.fold != null && !overlay) {
      final x = device.fold!.center.dx * scale;
      scaled = Stack(
        children: [
          scaled,
          Positioned(
            left: x - 1,
            top: 0,
            bottom: 0,
            width: 2,
            child: const IgnorePointer(
              child: ColoredBox(color: Color(0x55202124)),
            ),
          ),
        ],
      );
    }

    if (isFit) {
      // FitDebugOverlay works in page coordinates and measures tap
      // targets as drawn, so it sits outside the scaling, with the tap
      // target floor scaled to match, and its own MediaQuery carrying
      // the device size and the fold where the page draws it.
      scaled = MediaQuery(
        data: page.copyWith(
          size: size,
          textScaler: textScaler,
          displayFeatures: _features(_globalFold),
        ),
        child: FitScaleScope(
          config: fitConfig,
          child: FitDebugOverlay(
            enabled: overlay,
            minTapTarget: minTap * scale,
            panelAlignment: Alignment.bottomCenter,
            child: scaled,
          ),
        ),
      );
    }

    final theme = Theme.of(context);
    final bezel = PaneChrome.bezel;
    final frameRadius = 28 * scale + bezel;
    return SizedBox(
      width: _paneWidth(size, scale),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(
            excluding: widget.debugOverlay,
            child: SizedBox(
              height: PaneChrome.header,
              child: _Header(sizing: widget.sizing),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              color: const Color(0xFF1F2328),
              borderRadius: BorderRadius.circular(frameRadius),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x33000000),
                  blurRadius: 18,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: Padding(
              padding: EdgeInsets.all(bezel),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(frameRadius - bezel),
                child: ExcludeSemantics(
                  excluding: widget.debugOverlay && !isFit,
                  child: scaled,
                ),
              ),
            ),
          ),
          ExcludeSemantics(
            excluding: widget.debugOverlay,
            child: SizedBox(
              height: PaneChrome.counts,
              child: _Counts(problems: _problems, theme: theme, device: device),
            ),
          ),
        ],
      ),
    );
  }
}

double _paneWidth(Size device, double scale) {
  final frame = device.width * scale + 2 * PaneChrome.bezel;
  return frame > PaneChrome.minWidth ? frame : PaneChrome.minWidth;
}

/// Width and height a pane takes on the page at [scale].
Size paneSize(Size device, double scale) => Size(
  _paneWidth(device, scale),
  PaneChrome.header +
      device.height * scale +
      2 * PaneChrome.bezel +
      PaneChrome.counts,
);

bool _sameProblems(List<Problem> a, List<Problem> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

class _Header extends StatelessWidget {
  const _Header({required this.sizing});
  final Sizing sizing;

  @override
  Widget build(BuildContext context) {
    final isFit = sizing == Sizing.fitScale;
    final theme = Theme.of(context);
    return Center(
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: isFit ? 'fit_scale' : 'flutter_screenutil',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            TextSpan(
              text: isFit
                  ? '  context.fit · FitBox · FitSquare'
                  : '  .w  .h  .sp  .r',
              style: TextStyle(
                color: theme.colorScheme.onSurfaceVariant,
                fontFamily: 'monospace',
                fontSize: 12,
              ),
            ),
          ],
        ),
        style: const TextStyle(fontSize: 16),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

class _Counts extends StatelessWidget {
  const _Counts({
    required this.problems,
    required this.theme,
    required this.device,
  });

  final List<Problem> problems;
  final ThemeData theme;
  final Device device;

  static const _bad = Color(0xFFC62828);
  static const _good = Color(0xFF2E7D32);

  @override
  Widget build(BuildContext context) {
    final kinds = [
      for (final k in ProblemKind.values)
        if (k != ProblemKind.fold || device.fold != null) k,
    ];
    final total = problems.length;
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        children: [
          Text(
            total == 0
                ? 'No problems'
                : '$total problem${total == 1 ? '' : 's'}',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: total == 0 ? _good : _bad,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 6,
            runSpacing: 4,
            children: [for (final k in kinds) _chip(k)],
          ),
        ],
      ),
    );
  }

  Widget _chip(ProblemKind kind) {
    final mine = problems.where((p) => p.kind == kind).toList();
    final color = mine.isEmpty ? _good : _bad;
    final chip = Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        border: Border.all(color: color.withValues(alpha: 0.35)),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '${kind.label}  ${mine.length}',
        style: TextStyle(
          fontSize: 12,
          color: color,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
    if (mine.isEmpty) return chip;
    return Tooltip(
      message: mine.map((p) => p.message).join('\n'),
      waitDuration: const Duration(milliseconds: 150),
      child: chip,
    );
  }
}
