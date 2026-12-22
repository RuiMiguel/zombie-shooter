import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zombie_shooter/game/view/render_quality.dart';

void main() {
  group('RenderQuality.forPlatform', () {
    test('phones draw at a lower pixel ratio, with no frame cap', () {
      for (final platform in [
        TargetPlatform.android,
        TargetPlatform.iOS,
        TargetPlatform.fuchsia,
      ]) {
        final quality = RenderQuality.forPlatform(platform);
        expect(quality.maxPixelRatio, 1.5);
        expect(quality.maxFrameRate, isNull);
        expect(quality.animateNodes, isTrue);
        expect(quality.shadows, isFalse);
      }
    });

    test('desktops draw every refresh at up to 2x', () {
      for (final platform in [
        TargetPlatform.macOS,
        TargetPlatform.windows,
        TargetPlatform.linux,
      ]) {
        final quality = RenderQuality.forPlatform(platform);
        expect(quality.maxPixelRatio, 2);
        expect(quality.maxFrameRate, isNull);
        expect(quality.animateNodes, isTrue);
        expect(quality.shadows, isTrue);
      }
    });
  });

  group('pixelRatioFor', () {
    const quality = RenderQuality(maxPixelRatio: 1.5);

    test('caps a dense screen', () {
      expect(quality.pixelRatioFor(3), 1.5);
    });

    test('leaves a plain screen alone', () {
      expect(quality.pixelRatioFor(1), 1);
    });
  });
}
