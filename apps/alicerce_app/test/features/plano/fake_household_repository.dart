import 'dart:async';

import 'package:alicerce_core/alicerce_core.dart';

/// Preferências da família em memória: a gravação aparece na hora para quem
/// observa.
final class FakeHouseholdRepository implements HouseholdRepository {
  FakeHouseholdRepository({int emergencyMonths = 6})
    : _emergencyMonths = emergencyMonths;

  int _emergencyMonths;
  final _changes = StreamController<void>.broadcast();

  /// Os meses recebidos em cada gravação, na ordem.
  final savedEmergencyMonths = <int>[];

  @override
  Stream<int> watchEmergencyMonths() async* {
    yield _emergencyMonths;
    await for (final _ in _changes.stream) {
      yield _emergencyMonths;
    }
  }

  @override
  Future<void> saveEmergencyMonths(int months) async {
    savedEmergencyMonths.add(months);
    _emergencyMonths = months;
    _changes.add(null);
  }
}
