import 'dart:math' as math;

import 'package:flutter/foundation.dart';

/// How much the renderer is asked to do. A phone has many more pixels per
/// inch than a monitor and far less GPU, so it draws fewer of them.
class RenderQuality {
  const new({
    this.maxPixelRatio = 2,
    this.maxFrameRate,
    this.animateNodes = true,
    this.shadows = true,
  });

  /// The settings for [platform]: phones get a lower pixel ratio and no
  /// shadows. Nothing is capped in frame rate, so the HUD shows what the
  /// device really manages; pass `maxFrameRate: 30` below to bring the cap
  /// back.
  factory forPlatform(TargetPlatform platform) {
    return switch (platform) {
      TargetPlatform.android || TargetPlatform.iOS || TargetPlatform.fuchsia =>
        const RenderQuality(maxPixelRatio: 1.5, shadows: false),
      _ => const RenderQuality(),
    };
  }

  /// The most physical pixels drawn per logical pixel. A phone reports 3, so
  /// drawing at 3 shades nine times the pixels of a plain screen; 1.5 shades a
  /// quarter of that and is hard to tell apart on a small screen.
  final double maxPixelRatio;

  /// Frames per second to stop at, or null to draw on every display refresh.
  /// A divisor of the refresh rate (30 on 60 Hz) keeps the pace even.
  final double? maxFrameRate;

  /// Whether the models' own animations (the walk cycles stored in the .glb
  /// files) play. Each animated node is updated every frame, so with many
  /// zombies on screen switching them off shows how much that costs. Models
  /// then stay in their rest pose.
  final bool animateNodes;

  /// Whether the sun casts shadows. They draw every wall and character a
  /// second time, into the shadow map.
  final bool shadows;

  /// The pixel ratio to render at on a screen whose own ratio is
  /// [devicePixelRatio].
  double pixelRatioFor(double devicePixelRatio) =>
      math.min(devicePixelRatio, maxPixelRatio);
}
