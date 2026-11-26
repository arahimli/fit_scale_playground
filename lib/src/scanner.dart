import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import 'demo_screen.dart';

/// Thresholds, the same ones fit_scale's test harness uses.
const minTap = 48.0; // Material; iOS asks for 44
const minFont = 11.0; // the design's smallest size

enum ProblemKind {
  overflow('Overflow'),
  tapTarget('Tap target < 48'),
  smallText('Text < 11 px'),
  distorted('Distorted shape'),
  fold('Across the fold');

  const ProblemKind(this.label);
  final String label;
}

class Problem {
  const Problem(this.kind, this.message);
  final ProblemKind kind;
  final String message;

  @override
  bool operator ==(Object other) =>
      other is Problem && other.kind == kind && other.message == message;
  @override
  int get hashCode => Object.hash(kind, message);
}

/// Finds layout problems in one rendered pane.
///
/// Works in release builds (where Flutter does not report overflows),
/// and in the pane's own coordinates, so the scale the page draws the
/// pane at does not change any number.
///
/// * overflow: a Row/Column whose children are longer than it, or text
///   whose lines run past its box;
/// * tap target: the order button or a list tile shorter or narrower
///   than 48 px (the screen marks them with keys, as the harness does);
/// * small text: any text drawn below 11 px, system text size included;
/// * distorted: the round avatar is no longer round;
/// * fold: text lines or tap targets that cross the fold.
List<Problem> scanPane(BuildContext pane, {Rect? fold}) {
  final root = pane.findRenderObject();
  if (root is! RenderBox || !root.hasSize) return const [];
  final found = <Problem>[];
  final seen = <Problem>{};
  void add(ProblemKind kind, String message) {
    final p = Problem(kind, message);
    if (seen.add(p)) found.add(p);
  }

  Rect local(RenderBox box, [Rect? rect]) => MatrixUtils.transformRect(
    box.getTransformTo(root),
    rect ?? Offset.zero & box.size,
  );
  bool crossesFold(Rect r) {
    final f = fold;
    if (f == null || r.isEmpty) return false;
    // Strict comparisons, so a zero-width fold still counts as crossed.
    return r.left < f.right &&
        r.right > f.left &&
        r.top < f.bottom &&
        r.bottom > f.top;
  }

  // Render tree: flex overflow and text.
  final pending = <RenderObject>[root];
  while (pending.isNotEmpty) {
    final node = pending.removeLast();
    node.visitChildren(pending.add);
    if (node is RenderFlex && node.hasSize) {
      var used = 0.0;
      node.visitChildren((c) {
        if (c is RenderBox && c.hasSize) {
          used += node.direction == Axis.vertical
              ? c.size.height
              : c.size.width;
        }
      });
      final room = node.direction == Axis.vertical
          ? node.size.height
          : node.size.width;
      if (used > room + 0.5) {
        add(
          ProblemKind.overflow,
          '${node.direction == Axis.vertical ? 'Column' : 'Row'} '
          'overflows by ${(used - room).toStringAsFixed(1)} px',
        );
      }
    }
    if (node is RenderParagraph && node.hasSize && !node.size.isEmpty) {
      final text = node.text.toPlainText();
      final trimmed = text.trim();
      if (trimmed.isEmpty || _isIcon(trimmed)) continue;
      final lines = node.getBoxesForSelection(
        TextSelection(baseOffset: 0, extentOffset: text.length),
      );
      final bottom = lines.fold<double>(0, (m, b) => math.max(m, b.bottom));
      // Only the bottom: wrapped lines keep their trailing space, which
      // can stick out past the right edge without hiding anything.
      if (bottom > node.size.height + 1) {
        add(ProblemKind.overflow, '"${_snip(trimmed)}" is cut off');
      }
      _visitSpans(node.text, 14, (span, size) {
        final t = span.text?.trim() ?? '';
        if (t.isEmpty || _isIcon(t)) return;
        final px = node.textScaler.scale(size);
        if (px < minFont - 0.01) {
          add(
            ProblemKind.smallText,
            '"${_snip(t)}" drawn at ${px.toStringAsFixed(1)} px',
          );
        }
      });
      if (lines.map((b) => local(node, b.toRect())).any(crossesFold)) {
        add(ProblemKind.fold, '"${_snip(trimmed)}" crosses the fold');
      }
    }
  }

  // Element tree: the keyed controls and the avatar.
  void visit(Element e) {
    final key = e.widget.key;
    final box = e.renderObject;
    if (box is RenderBox && box.hasSize) {
      if (key == DemoKeys.button || key == DemoKeys.tile) {
        final name = key == DemoKeys.button ? 'Button' : 'Tile';
        final s = box.size;
        if (s.height < minTap - 0.01 || s.width < minTap - 0.01) {
          add(
            ProblemKind.tapTarget,
            '$name ${s.width.toStringAsFixed(0)}×'
            '${s.height.toStringAsFixed(0)} px',
          );
        }
        if (crossesFold(local(box))) {
          add(ProblemKind.fold, '$name crosses the fold');
        }
      }
      if (key == DemoKeys.avatar) {
        final s = box.size;
        final ratio = s.width / s.height;
        if ((ratio - 1).abs() > 0.05) {
          add(
            ProblemKind.distorted,
            'Avatar ${s.width.toStringAsFixed(0)}×'
            '${s.height.toStringAsFixed(0)} px, not round',
          );
        }
      }
    }
    e.visitChildElements(visit);
  }

  if (pane is Element) pane.visitChildElements(visit);
  return found;
}

void _visitSpans(
  InlineSpan span,
  double inherited,
  void Function(TextSpan span, double size) onSpan,
) {
  final size = span.style?.fontSize ?? inherited;
  if (span is TextSpan) {
    onSpan(span, size);
    for (final child in span.children ?? const <InlineSpan>[]) {
      _visitSpans(child, size, onSpan);
    }
  }
}

String _snip(String t) => t.length > 28 ? '${t.substring(0, 28)}…' : t;

/// Icon fonts put glyphs in the Unicode private use area.
bool _isIcon(String t) => t.runes.every((r) => r >= 0xE000 && r <= 0xF8FF);
