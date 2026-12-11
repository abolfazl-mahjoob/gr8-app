import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gr8_app/design_system/tokens/brand_assets.dart';

Future<void> prepareReviewFonts(
  WidgetTester tester, {
  required bool capture,
}) async {
  if (!capture) return;
  await tester.runAsync(() async {
    final path = Platform.environment['GR8_REVIEW_FONT'];
    if (path == null) throw StateError('Missing review font');
    final bytes = ByteData.sublistView(await File(path).readAsBytes());
    for (final family in ['Roboto', 'Ahem']) {
      final loader = FontLoader(family)..addFont(Future.value(bytes));
      await loader.load();
    }
    if (BrandAssets.enabled) {
      for (final entry in const {
        'Dana': ['Dana-Regular.ttf', 'Dana-DemiBold.ttf', 'Dana-Bold.ttf'],
        'Nunito': ['Nunito-Regular.ttf'],
        'Pinar': ['Pinar-Bold.ttf'],
      }.entries) {
        final loader = FontLoader(entry.key);
        for (final name in entry.value) {
          loader.addFont(
            Future.value(
              ByteData.sublistView(
                await File('assets/brand/$name').readAsBytes(),
              ),
            ),
          );
        }
        await loader.load();
      }
    }
  });
  await primeReviewBrandImages(tester);
}

/// Review captures run in a fake-async widget test. Prime the actual resized
/// providers for the shared shell, identity, security and media brand marks
/// in real async time, rather than warming only the full-size asset keys.
Future<void> primeReviewBrandImages(WidgetTester tester) async {
  final dpr = tester.view.devicePixelRatio;
  final widths = {
    for (final width in [44, 54, 62, 64, 70, 72, 76, 82, 84, 88, 164])
      ((width * dpr / 64).ceil() * 64).clamp(64, 1024).toInt(),
  };
  final configuration = ImageConfiguration(devicePixelRatio: dpr);
  await tester.runAsync(() async {
    for (final name in [BrandAssets.lightLogo, BrandAssets.icon]) {
      final asset = AssetImage(name);
      for (final provider in <ImageProvider<Object>>[
        asset,
        for (final width in widths) ResizeImage(asset, width: width),
      ]) {
        final stream = provider.resolve(configuration);
        final ready = Completer<void>();
        final listener = ImageStreamListener(
          (frame, synchronousCall) {
            frame.dispose();
            if (!ready.isCompleted) ready.complete();
          },
          onError: (error, stack) {
            if (!ready.isCompleted) ready.completeError(error, stack);
          },
        );
        stream.addListener(listener);
        try {
          await ready.future.timeout(const Duration(seconds: 15));
        } finally {
          stream.removeListener(listener);
        }
      }
    }
  });
}

Future<void> saveReview(
  WidgetTester tester,
  String name, {
  required bool capture,
  required Key surface,
  required String directoryName,
}) async {
  expect(tester.takeException(), isNull);
  if (!capture) return;
  await tester.runAsync(() async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(surface),
    );
    final image = await boundary.toImage();
    try {
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      if (png == null) throw StateError('No screenshot');
      final directory = Directory('build/$directoryName');
      await directory.create(recursive: true);
      await File(
        '${directory.path}/$name.png',
      ).writeAsBytes(png.buffer.asUint8List());
    } finally {
      image.dispose();
    }
  });
}
