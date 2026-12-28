import '../data/store.dart';
import '../platform/device.dart';

/// Everything screens are given.
class Deps {
  Deps({required this.store, required this.device, this.pinRounds = 120000});

  final Store store;
  final Device device;
  final int pinRounds;
}
