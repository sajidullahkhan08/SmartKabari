import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartkabari/core/theme/app_theme.dart';
import 'package:smartkabari/core/widgets/widgets.dart';

void main() {
  test('brand assets exist and are non-empty', () {
    for (final path in const [
      'assets/brand/logo_emblem.png',
      'assets/brand/logo_full.png',
    ]) {
      final file = File(path);
      expect(file.existsSync(), isTrue, reason: '$path is missing');
      expect(file.lengthSync(), greaterThan(1024), reason: '$path is empty');
    }
    expect(BrandMark.emblemAsset, 'assets/brand/logo_emblem.png');
    expect(BrandMark.fullAsset, 'assets/brand/logo_full.png');
    expect(BrandMark.tagline, 'Turn your waste into value');
  });

  test('Android launcher and splash resources are present', () {
    for (final density in const [
      'mdpi',
      'hdpi',
      'xhdpi',
      'xxhdpi',
      'xxxhdpi',
    ]) {
      for (final path in [
        'android/app/src/main/res/mipmap-$density/ic_launcher.png',
        'android/app/src/main/res/mipmap-$density/ic_launcher_foreground.png',
        'android/app/src/main/res/drawable-$density/ic_splash_logo.png',
      ]) {
        final file = File(path);
        expect(file.existsSync(), isTrue, reason: '$path is missing');
        expect(file.lengthSync(), greaterThan(0), reason: '$path is empty');
      }
    }
  });

  testWidgets('BrandMark.emblem and .hero render the packaged logo assets',
      (tester) async {
    Future<Image> pumpAndRead(Widget child) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(body: Center(child: child)),
        ),
      );
      await tester.pump();
      return tester.widget<Image>(find.byType(Image));
    }

    var image = await pumpAndRead(const BrandMark.emblem(size: 64));
    expect(
      (image.image as AssetImage).assetName,
      BrandMark.emblemAsset,
    );
    expect(image.semanticLabel, 'SmartKabari logo');

    image = await pumpAndRead(const BrandMark.hero(size: 120));
    expect((image.image as AssetImage).assetName, BrandMark.fullAsset);
    expect(image.semanticLabel, contains(BrandMark.tagline));
  });

  testWidgets('BrandMark.wordmark shows the name and tagline', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(body: Center(child: BrandMark.wordmark())),
      ),
    );
    await tester.pump();

    expect(find.byType(Image), findsOneWidget);
    expect(find.text('SmartKabari'), findsOneWidget);
    expect(find.text(BrandMark.tagline), findsOneWidget);
  });
}
