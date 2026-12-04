// coverage:ignore-file
// A component runs inside the engine's scene graph, which needs a GPU.
import 'package:flutter_scene/scene.dart';
import 'package:zombie_shooter/game/simulation/player.dart';
import 'package:zombie_shooter/game/view/animation_clips.dart';

/// Plays the soldier's walk only while the player is actually moving; unlike
/// a zombie, the soldier stands still when the player does.
///
/// `model` is the loaded model node whose `walk` animation to use.
class PlayerAnimator extends Component {
  new(this.player, {required Node model})
    : _walk = model.clipNamed('walk', loop: true)!;

  final Player player;
  final AnimationClip _walk;
  double _lastX = 0;
  double _lastZ = 0;

  @override
  void update(double deltaSeconds) {
    final moved = player.x != _lastX || player.z != _lastZ;
    _lastX = player.x;
    _lastZ = player.z;
    moved ? _walk.play() : _walk.pause();
  }
}
