import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gr8_app/design_system/tokens/brand_assets.dart';

Future<void> prepareReviewFonts(WidgetTester tester, {required bool capture}) async {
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
      for (final name in [BrandAssets.lightLogo, BrandAssets.darkLogo]) {
        final stream = AssetImage(name).resolve(ImageConfiguration.empty);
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

Future<void> saveReview(WidgetTester tester, String name, {required bool capture, required Key surface, required String directoryName}) async {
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

