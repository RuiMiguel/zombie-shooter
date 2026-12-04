// coverage:ignore-file
// A component runs inside the engine's scene graph, which needs a GPU.
import 'package:flutter_scene/scene.dart';
import 'package:zombie_shooter/game/simulation/zombie.dart';
import 'package:zombie_shooter/game/view/animation_blend.dart';
import 'package:zombie_shooter/game/view/animation_clips.dart';

/// Decides which of a zombie's animations show, from the zombie's state.
///
/// It walks until it is hit, flinches while `Zombie.hitTimer` runs, and falls
/// when it dies. The clips live in the model (made in Blender); this only
/// picks their blend weights, and the engine does the rest: a component is
/// called every frame before the node's animations advance.
///
/// `model` is the loaded model node whose animations to use, and `startAt`
/// (0 to 1) how far into the walk cycle it starts, so a crowd is not in step.
class ZombieAnimator extends Component {
  new(this.zombie, {required Node model, required double startAt})
    : _walk = model.clipNamed('walk', loop: true)!,
      _hit = model.clipNamed('hit', fitTo: Zombie.hitReaction)!,
      _die = model.clipNamed('die', fitTo: Zombie.fallDuration)! {
    _walk
      ..seek(startAt * model.walkLength)
      ..play();
    _hit.weight = 0;
    _die.weight = 0;
  }

  final Zombie zombie;
  final AnimationClip _walk;
  final AnimationClip _hit;
  final AnimationClip _die;

  /// The reaction time left on the previous frame: a bigger value now means a
  /// new hit, which restarts the flinch even while one is playing.
  double _lastHitTimer = 0;
  bool _dying = false;

  @override
  void update(double deltaSeconds) {
    if (!zombie.isActive) {
      _fall();
      return;
    }
    final timer = zombie.hitTimer;
    if (timer > _lastHitTimer) _hit.replay();
    _lastHitTimer = timer;

    final flinch = hitBlendFor(timer);
    _hit.weight = flinch;
    _walk.weight = 1 - flinch;
  }

  void _fall() {
    if (!_dying) {
      _dying = true;
      _die.replay();
    }
    final fall = dieBlendFor(zombie.deathTimer);
    _die.weight = fall;
    _hit.weight = 0;
    _walk.weight = 1 - fall;
  }
}

extension on Node {
  /// Length in seconds of the `walk` animation, to start part way through it.
  double get walkLength =>
      parsedAnimations.firstWhere((a) => a.name == 'walk').endTime;
}
