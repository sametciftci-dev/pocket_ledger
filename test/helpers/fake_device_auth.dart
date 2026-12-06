import 'dart:async';

import 'package:pocket_ledger/features/lock/domain/device_auth.dart';

/// The device's authentication, answering with [next] (or [results] in
/// turn). With [hold] set, each prompt stays open until it completes.
class FakeDeviceAuth implements DeviceAuth {
  FakeDeviceAuth({this.available = true, this.next = UnlockResult.success});

  bool available;
  UnlockResult next;
  final List<UnlockResult> results = [];
  Completer<void>? hold;
  final List<String> reasons = [];

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<UnlockResult> authenticate({
    required String reason,
    required String title,
    required String cancelLabel,
  }) async {
    reasons.add(reason);
    await hold?.future;
    return results.isEmpty ? next : results.removeAt(0);
  }
}
