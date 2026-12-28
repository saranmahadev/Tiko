import '../data/planner.dart';
import '../data/store.dart';
import '../data/vault.dart';
import '../platform/device.dart';

/// Everything screens are given.
class Deps {
  Deps({
    required this.store,
    required this.device,
    this.pinRounds = 120000,
    this.snapshots,
  });

  /// Null where no snapshots are kept.
  final Snapshots? snapshots;

  final Store store;
  final Device device;
  final int pinRounds;

  Planner get planner => Planner(store);

  /// simple, standard or power.
  String get mode => store.setting('mode') ?? 'standard';
}
