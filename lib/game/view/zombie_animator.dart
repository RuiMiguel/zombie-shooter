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
/// Only the clips in use are attached to the model. The engine samples every
/// attached clip on every frame, even at weight 0, so a walking zombie carries
/// `walk` alone: `hit` is attached when it is hit and removed afterwards, and
/// `die` replaces the others when it dies.
///
/// `model` is the loaded model node whose animations to use, and `startAt`
/// (0 to 1) how far into the walk cycle it starts, so a crowd is not in step.
class ZombieAnimator extends Component {
  new(this.zombie, {required Node model, required double startAt})
    : _model = model,
      _walk = model.clipNamed('walk', loop: true) {
    _walk!
      ..seek(startAt * model.walkLength)
      ..play();
  }

  final Zombie zombie;
  final Node _model;
  AnimationClip? _walk;
  AnimationClip? _hit;
  AnimationClip? _die;

  /// The reaction time left on the previous frame: a bigger value now means a
  /// new hit, which restarts the flinch even while one is playing.
  double _lastHitTimer = 0;

  @override
  void update(double deltaSeconds) {
    if (!zombie.isActive) {
      _fall();
      return;
    }
    final timer = zombie.hitTimer;
    if (timer > _lastHitTimer) {
      _hit ??= _model.clipNamed('hit', fitTo: Zombie.hitReaction);
      _hit?.replay();
    }
    _lastHitTimer = timer;
    if (timer <= 0) _hit = _detach(_hit);

    final flinch = hitBlendFor(timer);
    _hit?.weight = flinch;
    _walk?.weight = 1 - flinch;
  }

  void _fall() {
    if (_die == null) {
      _die = _model.clipNamed('die', fitTo: Zombie.fallDuration);
      _die?.replay();
      _hit = _detach(_hit);
    }
    final fall = dieBlendFor(zombie.deathTimer);
    _die?.weight = fall;
    _walk?.weight = 1 - fall;
    // Once the fall has fully taken over, the walk has nothing left to add.
    if (fall >= 1) _walk = _detach(_walk);
  }

  /// Removes [clip] from the model, if there is one, and returns null to
  /// forget it.
  Null _detach(AnimationClip? clip) {
    if (clip != null) _model.removeAnimationClip(clip);
    return null;
  }
}

extension on Node {
  /// Length in seconds of the `walk` animation, to start part way through it.
  double get walkLength =>
      parsedAnimations.firstWhere((a) => a.name == 'walk').endTime;
}
