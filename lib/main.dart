import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'src/devices.dart';
import 'src/pane.dart';

void main() => runApp(const PlaygroundApp());

const _pubUrl = 'https://pub.dev/packages/fit_scale';
const _repoUrl = 'https://github.com/arahimli/fit_scale';
const _articleUrl =
    'https://medium.com/@arahimli/your-flutter-app-breaks-on-small-phones-heres-a-live-demo-of-why-and-the-fix-cea5fe840a3a';
const _sourceUrl = 'https://github.com/arahimli/fit_scale_playground';

/// What the page shows first.
class PlaygroundState {
  const PlaygroundState({
    this.device = 1,
    this.text = 1.0,
    this.overlay = false,
  });

  /// From the page URL, so a link can open a given case:
  /// `?device=1&text=1.3&overlay=1`.
  factory PlaygroundState.fromUrl() {
    final q = Uri.base.queryParameters;
    final device = int.tryParse(q['device'] ?? '') ?? 1;
    final text = double.tryParse(q['text'] ?? '') ?? 1.0;
    return PlaygroundState(
      device: device.clamp(0, devices.length - 1),
      text: (text.clamp(1.0, 2.0) * 10).roundToDouble() / 10,
      overlay: q['overlay'] == '1',
    );
  }

  final int device;
  final double text;
  final bool overlay;
}

class PlaygroundApp extends StatelessWidget {
  const PlaygroundApp({super.key, this.initial});

  /// Null: read it from the URL.
  final PlaygroundState? initial;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'fit_scale playground',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Roboto',
        colorSchemeSeed: const Color(0xFF2D5BFF),
        scaffoldBackgroundColor: const Color(0xFFFAFAFB),
      ),
      home: PlaygroundPage(initial: initial ?? PlaygroundState.fromUrl()),
    );
  }
}

class PlaygroundPage extends StatefulWidget {
  const PlaygroundPage({super.key, required this.initial});

  final PlaygroundState initial;

  @override
  State<PlaygroundPage> createState() => _PlaygroundPageState();
}

class _PlaygroundPageState extends State<PlaygroundPage> {
  late int _device = widget.initial.device;
  late double _text = widget.initial.text;
  late bool _overlay = widget.initial.overlay;
  bool _halfOpen = true;

  Device get device => devices[_device];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, c) {
            final roomy = c.maxWidth >= 720 && c.maxHeight >= 620;
            final top = [
              ExcludeSemantics(
                excluding: _overlay,
                child: _intro(context, compact: !roomy),
              ),
              ExcludeSemantics(
                excluding: _overlay,
                child: _controls(compact: !roomy),
              ),
            ];
            if (roomy) {
              return Column(
                children: [
                  ...top,
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, area) => _panes(area.biggest),
                    ),
                  ),
                  ExcludeSemantics(excluding: _overlay, child: _footnote()),
                ],
              );
            }
            // Small windows (phones): scroll, panes one above the other.
            final width = c.maxWidth - 32;
            final scale = math.min(
              1.0,
              math.min(
                (width - 2 * PaneChrome.bezel) / device.size.width,
                520 / device.size.height,
              ),
            );
            return SingleChildScrollView(
              child: Column(
                children: [
                  ...top,
                  const SizedBox(height: 8),
                  _pane(Sizing.screenutil, scale),
                  const SizedBox(height: 16),
                  _pane(Sizing.fitScale, scale),
                  ExcludeSemantics(excluding: _overlay, child: _footnote()),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  /// Side by side or one above the other, whichever draws them bigger.
  Widget _panes(Size area) {
    const gap = 32.0;
    const pad = 16.0;
    final d = device.size;
    double fit(double w, double h) {
      final s = math.min(
        (w - 2 * PaneChrome.bezel) / d.width,
        (h - PaneChrome.header - PaneChrome.counts - 2 * PaneChrome.bezel) /
            d.height,
      );
      return s.clamp(0.1, 1.0);
    }

    final rowScale = fit((area.width - gap - 2 * pad) / 2, area.height - pad);
    final columnScale = fit(area.width - 2 * pad, (area.height - gap) / 2);
    final side = rowScale >= columnScale;
    final scale = side ? rowScale : columnScale;
    final panes = [
      _pane(Sizing.screenutil, scale),
      SizedBox(width: gap, height: gap * 0.5),
      _pane(Sizing.fitScale, scale),
    ];
    return Center(
      child: side
          ? Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: panes,
            )
          : Column(mainAxisSize: MainAxisSize.min, children: panes),
    );
  }

  Widget _pane(Sizing sizing, double scale) => DevicePane(
    key: ValueKey(sizing),
    sizing: sizing,
    device: device,
    textScale: _text,
    foldHalfOpen: _halfOpen,
    scale: scale,
    debugOverlay: _overlay,
  );

  Widget _intro(BuildContext context, {required bool compact}) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Column(
        children: [
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 4,
            children: [
              Text(
                'fit_scale playground',
                style:
                    (compact
                            ? theme.textTheme.titleLarge
                            : theme.textTheme.headlineSmall)
                        ?.copyWith(fontWeight: FontWeight.w700),
              ),
              _link('pub.dev', _pubUrl),
              _link('GitHub', _repoUrl),
              _link('Article', _articleUrl),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'One order screen, sized two ways. Pick a small phone or raise '
            'the system text size and count what breaks.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _link(String label, String url) => TextButton(
    onPressed: () => launchUrl(Uri.parse(url)),
    child: Text(label),
  );

  Widget _controls({required bool compact}) {
    final hasFold = device.fold != null;
    final chips = [
      for (var i = 0; i < devices.length; i++)
        ChoiceChip(
          label: Text(devices[i].label),
          selected: i == _device,
          onSelected: (_) => setState(() => _device = i),
        ),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
      child: Column(
        children: [
          if (compact)
            // One scrolling row on phones instead of seven wrapped ones.
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final chip in chips)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: chip,
                    ),
                ],
              ),
            )
          else
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 6,
              runSpacing: 6,
              children: chips,
            ),
          const SizedBox(height: 6),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 20,
            runSpacing: 4,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('System text size'),
                  SizedBox(
                    width: compact ? 160 : 220,
                    child: Slider(
                      value: _text,
                      min: 1,
                      max: 2,
                      divisions: 10,
                      label: '×${_text.toStringAsFixed(1)}',
                      onChanged: (v) => setState(() => _text = v),
                    ),
                  ),
                  SizedBox(
                    width: 36,
                    child: Text(
                      '×${_text.toStringAsFixed(1)}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Switch(
                    value: _overlay,
                    onChanged: (v) => setState(() => _overlay = v),
                  ),
                  const SizedBox(width: 6),
                  const Text('FitDebugOverlay on the fit_scale side'),
                ],
              ),
              if (hasFold)
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: true, label: Text('Half-opened')),
                    ButtonSegment(value: false, label: Text('Flat')),
                  ],
                  selected: {_halfOpen},
                  showSelectedIcon: false,
                  onSelectionChanged: (s) =>
                      setState(() => _halfOpen = s.first),
                ),
            ],
          ),
          if (device.note != null)
            Text(
              '${device.name}: ${device.note}',
              style: const TextStyle(fontSize: 12, color: Colors.black54),
            ),
        ],
      ),
    );
  }

  Widget _footnote() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const Text(
            'flutter_screenutil keeps one global scale, so two panes of '
            'different sizes cannot both use ScreenUtilInit. The left pane '
            'applies its formulas per pane: .w = v·width/360, '
            '.h = v·height/690, .sp = .w, .r = min of both; a test checks '
            'them against the package. Problems are counted live in each '
            'pane\'s own pixels: tap targets under 48 px (fit_scale is set to '
            'minTapTarget: 48; its default is 44 on Apple platforms), text '
            'under 11 px, overflow, a round avatar that is not round.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11.5, color: Colors.black54),
          ),
          _link('Source', _sourceUrl),
        ],
      ),
    );
  }
}
