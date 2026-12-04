// coverage:ignore-file
// Animation clips come from the engine's scene graph, which needs a GPU.
import 'package:flutter_scene/scene.dart';

/// Finds animations by name on a loaded model.
extension NodeClips on Node {
  /// A new clip for the animation called [name] stored in this model, paused
  /// at its start, or null when the model has none.
  ///
  /// [fitTo] is how many seconds the clip should take: the model's own length
  /// (frames in Blender) is scaled to it, so the game decides how long a
  /// flinch or a fall lasts. [loop] makes it start again when it ends.
  AnimationClip? clipNamed(String name, {double? fitTo, bool loop = false}) {
    for (final animation in parsedAnimations) {
      if (animation.name != name) continue;
      final clip = createAnimationClip(animation)..loop = loop;
      if (fitTo != null) clip.playbackTimeScale = animation.endTime / fitTo;
      return clip;
    }
    return null;
  }
}
