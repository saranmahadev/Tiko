import '../data/lock.dart';
import '../data/planner.dart';
import '../data/store.dart';
import '../data/vault.dart';
import '../platform/device.dart';
import 'cues.dart';

/// Everything screens are given.
class Deps {
  Deps({
    required this.store,
    required this.device,
    this.pinRounds = 120000,
    this.backupRounds = 600000,
    this.snapshots,
  });

  late final cues = Cues(this);

  /// Sounds and haptics follow what is done to the data.
  void listen() => store.onStep = cues.step;

  /// Null where no snapshots are kept.
  final Snapshots? snapshots;

  final Store store;
  final Device device;
  final int pinRounds;

  /// A backup file can be attacked at leisure, so its key is slower to make.
  final int backupRounds;

  Planner get planner => Planner(store);

  Lock get lock => Lock(store, device, rounds: pinRounds);
}
