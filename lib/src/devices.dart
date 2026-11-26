import 'dart:ui';

/// A device the playground can render, in logical pixels.
class Device {
  const Device(this.name, this.size, {this.fold, this.note});

  final String name;
  final Size size;

  /// Where the fold runs, in the device's own coordinates. Null for a
  /// regular screen.
  final Rect? fold;

  /// Shown under the picker, e.g. "cover screen".
  final String? note;

  String get label =>
      '$name · ${size.width.toStringAsFixed(0)}×'
      '${size.height.toStringAsFixed(0)}';
}

/// Smallest first, then the large and rotated ones.
const devices = <Device>[
  Device(
    'Galaxy Z Fold',
    Size(280, 653),
    note: 'cover screen, the narrowest phone screen in use',
  ),
  Device('iPhone SE (1st gen)', Size(320, 568)),
  Device('Android compact', Size(360, 640)),
  Device('iPhone 16 Pro', Size(402, 874)),
  Device('iPad mini', Size(744, 1133)),
  Device('Phone landscape', Size(874, 402), note: 'iPhone 16 Pro rotated'),
  Device(
    'Pixel Fold',
    Size(841, 701),
    fold: Rect.fromLTWH(420.5, 0, 0, 701),
    note: 'inner screen, vertical fold in the middle',
  ),
];
