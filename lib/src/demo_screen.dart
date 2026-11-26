import 'package:flutter/material.dart';

import 'sizer.dart';

/// Keys the tests use to measure the screen.
abstract class DemoKeys {
  static const avatar = Key('avatar');
  static const button = Key('button');
  static const tile = Key('tile');
  static const caption = Key('caption');
  static const avatarText = Key('avatarText');
}

/// A typical sales screen drawn on a 360x690 design.
/// Same widget tree for both sizers; only the numbers differ.
class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key, required this.s});

  final Sizer s;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F5F7),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(s.w(16)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _header(),
              SizedBox(height: s.h(16)),
              _tariffCard(),
              SizedBox(height: s.h(16)),
              for (final label in const [
                'Shipping address',
                'Payment method',
                'Delivery options',
              ])
                _tile(label),
              SizedBox(height: s.h(8)),
              Text(
                'Prices include VAT',
                key: DemoKeys.caption,
                style: TextStyle(fontSize: s.sp(11), color: Colors.black54),
              ),
              SizedBox(height: s.h(24)),
              SizedBox(
                key: DemoKeys.button,
                height: s.tap(48),
                child: FilledButton(
                  onPressed: () {},
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFE4002B),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(s.r(12)),
                    ),
                  ),
                  child: Text(
                    'Place order',
                    style: TextStyle(fontSize: s.sp(16)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header() {
    return Row(
      children: [
        // README style: width .w, height .h
        Container(
          key: DemoKeys.avatar,
          width: s.w(56),
          height: s.h(56),
          decoration: const BoxDecoration(
            color: Color(0xFF2D5BFF),
            shape: BoxShape.rectangle,
            borderRadius: BorderRadius.all(Radius.circular(999)),
          ),
          alignment: Alignment.center,
          child: Text(
            'JD',
            style: TextStyle(
              fontSize: s.sp(18),
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        SizedBox(width: s.w(12)),
        Expanded(
          child: Text(
            'Order summary',
            style: TextStyle(fontSize: s.sp(20), fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }

  Widget _tariffCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(s.r(16)),
      ),
      padding: EdgeInsets.all(s.w(16)),
      child: s.box(
        height: 104,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Wireless Headphones',
              style: TextStyle(fontSize: s.sp(18), fontWeight: FontWeight.w700),
            ),
            SizedBox(height: s.h(6)),
            Text(
              'Noise cancelling, 30-hour battery and USB-C fast charging.',
              style: TextStyle(fontSize: s.sp(14), color: Colors.black87),
            ),
            SizedBox(height: s.h(8)),
            Row(
              children: [
                Expanded(
                  child: Text('Total', style: TextStyle(fontSize: s.sp(14))),
                ),
                Text(
                  '\$129.00',
                  style: TextStyle(
                    fontSize: s.sp(16),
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

  Widget _tile(String label) {
    return Padding(
      padding: EdgeInsets.only(bottom: s.h(8)),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(s.r(12)),
        child: InkWell(
          onTap: () {},
          child: KeyedSubtree(
            key: DemoKeys.tile,
            child: s.box(
              height: 52,
              interactive: true,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: s.w(16)),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(label, style: TextStyle(fontSize: s.sp(15))),
                    ),
                    Icon(Icons.chevron_right, size: s.r(24)),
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
