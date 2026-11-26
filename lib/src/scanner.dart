import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import 'demo_screen.dart';

/// Thresholds, the same ones fit_scale's test harness uses.
const minTap = 48.0; // Material; iOS asks for 44
const minFont = 11.0; // the design's smallest size

enum ProblemKind {
  overflow('Overflow', Color(0xFFEF6C00)),
  tapTarget('Tap target < 48', Color(0xFFE53935)),
  smallText('Text < 11 px', Color(0xFF8E24AA)),
  distorted('Distorted shape', Color(0xFF1E88E5)),
  fold('Across the fold', Color(0xFF00897B));

  const ProblemKind(this.label, this.color);
  final String label;

  /// Outline color on the screen and dot color on the count chip.
  final Color color;
}

class Problem {
  const Problem(this.kind, this.message, this.rect);
  final ProblemKind kind;
  final String message;

  /// Where it is, in the pane's own (device) pixels.
  final Rect rect;

  @override
  bool operator ==(Object other) =>
      other is Problem &&
      other.kind == kind &&
      other.message == message &&
      other.rect == rect;
  @override
  int get hashCode => Object.hash(kind, message, rect);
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
  final seen = <String>{};
  void add(ProblemKind kind, String message, Rect rect) {
    if (seen.add('${kind.name} $message')) {
      found.add(Problem(kind, message, rect));
    }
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
        // The flex plus the part of its children that sticks out.
        final box = local(node);
        add(
          ProblemKind.overflow,
          '${node.direction == Axis.vertical ? 'Column' : 'Row'} '
          'overflows by ${(used - room).toStringAsFixed(1)} px',
          node.direction == Axis.vertical
              ? Rect.fromLTWH(box.left, box.top, box.width, used)
              : Rect.fromLTWH(box.left, box.top, used, box.height),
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
      final box = local(node);
      // Only the bottom: wrapped lines keep their trailing space, which
      // can stick out past the right edge without hiding anything.
      if (bottom > node.size.height + 1) {
        add(
          ProblemKind.overflow,
          '"${_snip(trimmed)}" is cut off',
          local(node, Rect.fromLTWH(0, 0, node.size.width, bottom)),
        );
      }
      _visitSpans(node.text, 14, (span, size) {
        final t = span.text?.trim() ?? '';
        if (t.isEmpty || _isIcon(t)) return;
        final px = node.textScaler.scale(size);
        if (px < minFont - 0.01) {
          add(
            ProblemKind.smallText,
            '"${_snip(t)}" drawn at ${px.toStringAsFixed(1)} px',
            box,
          );
        }
      });
      final crossing = lines
          .map((b) => local(node, b.toRect()))
          .where(crossesFold)
          .toList();
      if (crossing.isNotEmpty) {
        add(
          ProblemKind.fold,
          '"${_snip(trimmed)}" crosses the fold',
          crossing.reduce((a, b) => a.expandToInclude(b)),
        );
      }
    }
  }

  // Element tree: the keyed controls and the avatar.
  void visit(Element e) {
    final key = e.widget.key;
    final box = e.renderObject;
    if (box is RenderBox && box.hasSize) {
      if (key == DemoKeys.button || key == DemoKeys.tile) {
        final label = _firstText(box);
        final name =
            '${key == DemoKeys.button ? 'Button' : 'Tile'}'
            '${label == null ? '' : ' "${_snip(label)}"'}';
        final s = box.size;
        if (s.height < minTap - 0.01 || s.width < minTap - 0.01) {
          add(
            ProblemKind.tapTarget,
            '$name ${s.width.toStringAsFixed(0)}×'
            '${s.height.toStringAsFixed(0)} px',
            local(box),
          );
        }
        if (crossesFold(local(box))) {
          add(ProblemKind.fold, '$name crosses the fold', local(box));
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
            local(box),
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

/// The first piece of text inside [root], to name a control.
String? _firstText(RenderObject root) {
  final pending = <RenderObject>[root];
  while (pending.isNotEmpty) {
    final node = pending.removeAt(0);
    if (node is RenderParagraph) {
      final t = node.text.toPlainText().trim();
      if (t.isNotEmpty && !_isIcon(t)) return t;
    }
    node.visitChildren(pending.add);
  }
  return null;
}

String _snip(String t) => t.length > 28 ? '${t.substring(0, 28)}…' : t;

/// Icon fonts put glyphs in the Unicode private use area.
bool _isIcon(String t) => t.runes.every((r) => r >= 0xE000 && r <= 0xF8FF);
