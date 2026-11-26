# fit_scale playground

**Live: https://arahimli.github.io/fit_scale_playground/**

The story behind it: [Your Flutter app breaks on small phones. Here's a live demo of why — and the fix](https://medium.com/@arahimli/your-flutter-app-breaks-on-small-phones-heres-a-live-demo-of-why-and-the-fix-cea5fe840a3a) (Medium).

One "Order summary" screen, rendered twice side by side: once sized the
[flutter_screenutil](https://pub.dev/packages/flutter_screenutil) way
(`.w`, `.h`, `.sp`, `.r`, fixed `SizedBox(height: x.h)`), once with
[fit_scale](https://pub.dev/packages/fit_scale) (`context.fit`, `FitBox`,
`FitSquare`, `FitText`, `FitLayout`, `FitHingeLayout`). Pick a device,
drag the system text size, and each pane counts what breaks.

![iPhone SE at system text size ×2.0](doc/iphone-se-text-2x.jpg)

## What you can change

* **Device**: Galaxy Z Fold cover (280×653), iPhone SE 1st gen (320×568),
  Android compact (360×640), iPhone 16 Pro (402×874), iPad mini (744×1133),
  a phone in landscape (874×402), and the Pixel Fold inner screen (841×701)
  with a simulated fold, half-opened or flat.
* **System text size**: ×1.0 to ×2.0.
* **FitDebugOverlay** on the fit_scale pane: the window class, scale
  factors and fold, with any problem outlined on screen.

Each pane gets its own `MediaQuery` (size, `textScaler`,
`displayFeatures`) and is drawn at the device's own size, then scaled down
to fit the page.

## What is counted

Under each pane, live, in the pane's own pixels (so the page's scaling
does not change the numbers), in release builds. Every problem is outlined
on the screen in its color; tap a count to outline only that kind and list
each one (e.g. `Tile "Shipping address" 263×44 px`):

| Problem | Rule |
| --- | --- |
| Overflow | a Row/Column whose children are longer than it, or text whose lines run past the bottom of its box |
| Tap target < 48 | the order button or a list tile under 48 px (Material) |
| Text < 11 px | any text drawn below the design's smallest size, system text size included |
| Distorted shape | the round avatar is no longer round (width/height off by more than 5 %) |
| Across the fold | text lines or tap targets crossing the fold (Pixel Fold only) |

fit_scale's tap target floor defaults to 44 px on Apple platforms and
48 px elsewhere; the page sets `minTapTarget: 48` so it does not depend on
the visitor's OS.

## Why the screenutil side is computed

flutter_screenutil keeps its scale in one global singleton, so two panes
of different sizes cannot both sit under `ScreenUtilInit` on one page.
The left pane applies the same formulas per pane, with the package
defaults (`minTextAdapt: false`, `splitScreenMode: false`):

* `.w = v × width / 360`
* `.h = v × height / 690`
* `.r = v × min(width / 360, height / 690)`
* `.sp = v × width / 360`

[`test/linear_screenutil_test.dart`](test/linear_screenutil_test.dart)
runs the real flutter_screenutil 5.9.3 on every device in the picker and
checks the numbers match.

## More screenshots

| Phone landscape, text ×1.5 | Pixel Fold, half-opened, with FitDebugOverlay |
| --- | --- |
| ![](doc/landscape-text-1.5x.jpg) | ![](doc/pixel-fold-overlay.jpg) |

## Link to a given case

`?device=<index>&text=<1.0–2.0>&overlay=1`, with the device index in
picker order (0 = Galaxy Z Fold cover). For example
[`?device=1&text=2`](https://arahimli.github.io/fit_scale_playground/?device=1&text=2)
opens the iPhone SE at text size ×2.0.

## Run it

```bash
flutter run -d chrome
```

```bash
flutter test
```

```bash
flutter build web --release --no-web-resources-cdn --base-href /fit_scale_playground/
```

Pushing to `main` builds, tests and deploys to GitHub Pages
(`.github/workflows/deploy.yml`). Fonts (Roboto, Apache 2.0) and CanvasKit
are bundled, so the page loads nothing from a CDN.

The demo screens are copied from fit_scale's comparison project.
