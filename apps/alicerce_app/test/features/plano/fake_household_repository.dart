import 'dart:async';

import 'package:alicerce_core/alicerce_core.dart';

/// Preferências da família em memória: a gravação aparece na hora para quem
/// observa.
final class FakeHouseholdRepository implements HouseholdRepository {
  FakeHouseholdRepository({
    int emergencyMonths = 6,
    Money monthlyInvestmentGoal = Money.zero,
    String name = 'Ana, Davi e Elisa',
  }) : _emergencyMonths = emergencyMonths,
       _monthlyInvestmentGoal = monthlyInvestmentGoal,
       _name = name;

  String _name;
  int _emergencyMonths;

  /// Os nomes recebidos em cada gravação, na ordem.
  final savedNames = <String>[];

  @override
  Stream<String> watchName() async* {
    yield _name;
    await for (final _ in _changes.stream) {
      yield _name;
    }
  }

  @override
  Future<void> saveName(String name) async {
    savedNames.add(name);
    _name = name.trim();
    _changes.add(null);
  }

  Money _monthlyInvestmentGoal;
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

  /// As metas recebidas em cada gravação, na ordem.
  final savedMonthlyInvestmentGoals = <Money>[];

  @override
  Stream<Money> watchMonthlyInvestmentGoal() async* {
    yield _monthlyInvestmentGoal;
    await for (final _ in _changes.stream) {
      yield _monthlyInvestmentGoal;
    }
  }

  @override
  Future<void> saveMonthlyInvestmentGoal(Money goal) async {
    savedMonthlyInvestmentGoals.add(goal);
    _monthlyInvestmentGoal = goal;
    _changes.add(null);
  }
}
