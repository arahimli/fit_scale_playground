import 'package:fit_scale/fit_scale.dart';
import 'package:flutter/material.dart';

import 'demo_screen.dart';

/// The same screen as [DemoScreen], written with the real fit_scale
/// package: context.fit, FitBox instead of fixed heights, FitSquare for
/// the avatar.
class FitScaleDemoScreen extends StatelessWidget {
  const FitScaleDemoScreen({
    super.key,
    this.fitAvatarText = false,
    this.adaptive = false,
    this.hingeAware = false,
  });

  /// Draw the avatar initials with FitText inside the circle's inner
  /// square instead of a plain Text.
  final bool fitAvatarText;

  /// Two columns from the medium window class up, via FitLayout.
  final bool adaptive;

  /// Summary and actions on either side of a fold, via FitHingeLayout.
  final bool hingeAware;

  @override
  Widget build(BuildContext context) {
    final fit = context.fit;
    final summary = [
      _header(fit),
      SizedBox(height: fit.h(16)),
      _tariffCard(fit),
    ];
    final actions = _actions(fit);
    Widget column(List<Widget> children) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
    final oneColumn = column([
      ...summary,
      SizedBox(height: fit.h(16)),
      ...actions,
    ]);
    Widget scroll(Widget child) =>
        SingleChildScrollView(padding: EdgeInsets.all(fit.w(16)), child: child);
    final body = !adaptive
        ? oneColumn
        : FitLayout(
            compact: (_) => oneColumn,
            medium: (_) => Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: column(summary)),
                SizedBox(width: fit.w(24)),
                Expanded(child: column(actions)),
              ],
            ),
          );
    return Scaffold(
      backgroundColor: const Color(0xFFF4F5F7),
      body: SafeArea(
        child: !hingeAware
            ? scroll(body)
            : FitHingeLayout(
                single: (_) => scroll(body),
                start: (_) => scroll(column(summary)),
                end: (_) => scroll(column(actions)),
              ),
      ),
    );
  }

  List<Widget> _actions(FitScaleData fit) {
    return [
      for (final label in const [
        'Shipping address',
        'Payment method',
        'Delivery options',
      ])
        _tile(fit, label),
      SizedBox(height: fit.h(8)),
      Text(
        'Prices include VAT',
        key: DemoKeys.caption,
        style: TextStyle(fontSize: fit.sp(11), color: Colors.black54),
      ),
      SizedBox(height: fit.h(24)),
      KeyedSubtree(
        key: DemoKeys.button,
        child: FitBox(
          height: 48,
          interactive: true,
          child: FilledButton(
            onPressed: () {},
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFE4002B),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(fit.r(12)),
              ),
            ),
            child: Text('Place order', style: TextStyle(fontSize: fit.sp(16))),
          ),
        ),
      ),
    ];
  }

  Widget _header(FitScaleData fit) {
    return Row(
      children: [
        KeyedSubtree(
          key: DemoKeys.avatar,
          child: FitSquare(
            size: 56,
            child: DecoratedBox(
              decoration: const BoxDecoration(
                color: Color(0xFF2D5BFF),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: fitAvatarText
                    // A square inside a circle is ~0.7 of its diameter.
                    ? Padding(
                        padding: EdgeInsets.all(fit.r(8)),
                        child: Center(
                          child: FitText(
                            'JD',
                            key: DemoKeys.avatarText,
                            style: TextStyle(
                              fontSize: fit.sp(18),
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      )
                    : Text(
                        'JD',
                        key: DemoKeys.avatarText,
                        style: TextStyle(
                          fontSize: fit.sp(18),
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              ),
            ),
          ),
        ),
        SizedBox(width: fit.w(12)),
        Expanded(
          child: Text(
            'Order summary',
            style: TextStyle(fontSize: fit.sp(20), fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }

  Widget _tariffCard(FitScaleData fit) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(fit.r(16)),
      ),
      padding: EdgeInsets.all(fit.w(16)),
      child: FitBox(
        height: 104,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Wireless Headphones',
              style: TextStyle(
                fontSize: fit.sp(18),
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: fit.h(6)),
            Text(
              'Noise cancelling, 30-hour battery and USB-C fast charging.',
              style: TextStyle(fontSize: fit.sp(14), color: Colors.black87),
            ),
            SizedBox(height: fit.h(8)),
            Row(
              children: [
                Expanded(
                  child: Text('Total', style: TextStyle(fontSize: fit.sp(14))),
                ),
                Text(
                  '\$129.00',
                  style: TextStyle(
                    fontSize: fit.sp(16),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _tile(FitScaleData fit, String label) {
    return Padding(
      padding: EdgeInsets.only(bottom: fit.h(8)),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(fit.r(12)),
        child: InkWell(
          onTap: () {},
          child: KeyedSubtree(
            key: DemoKeys.tile,
            child: FitBox(
              height: 52,
              interactive: true,
              alignment: Alignment.center,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: fit.w(16)),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        label,
                        style: TextStyle(fontSize: fit.sp(15)),
                      ),
                    ),
                    Icon(Icons.chevron_right, size: fit.r(24)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
