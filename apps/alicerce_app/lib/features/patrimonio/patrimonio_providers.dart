import 'dart:async';

import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/session/repositories.dart';
import '../../app/state/when_all_loaded.dart';
import '../contas/contas_providers.dart';
import '../investimentos/investimentos_providers.dart';

/// Quantos meses o gráfico de evolução do patrimônio líquido mostra, no
/// máximo, quando a família escolhe "24m".
const netWorthEvolutionLongestRange = 24;

/// Bens da família, atualizados a cada gravação.
final possessionsProvider = StreamProvider<List<Possession>>(
  (ref) => ref.watch(possessionRepositoryProvider).watchAll(),
);

/// Financiamentos e dívidas, atualizados a cada gravação.
final debtsProvider = StreamProvider<List<Debt>>(
  (ref) => ref.watch(debtRepositoryProvider).watchAll(),
);

/// As fotografias mensais do patrimônio, atualizadas a cada gravação.
final netWorthSnapshotsProvider = StreamProvider<List<NetWorthSnapshot>>(
  (ref) => ref.watch(netWorthSnapshotRepositoryProvider).watchAll(),
);

/// O patrimônio de hoje: investimentos, saldo nas contas e bens, menos as
/// dívidas. Só existe quando as quatro fontes já carregaram.
final netWorthProvider = Provider<AsyncValue<NetWorth>>((ref) {
  final portfolio = ref.watch(portfolioProvider);
  final accounts = ref.watch(accountsProvider);
  final possessions = ref.watch(possessionsProvider);
  final debts = ref.watch(debtsProvider);
  return whenAllLoaded(
    [portfolio, accounts, possessions, debts],
    () => NetWorth(
      investments: portfolio.requireValue.total,
      accountsBalance: Money.sum(
        accounts.requireValue.map((account) => account.balance),
      ),
      possessions: possessions.requireValue,
      debts: debts.requireValue,
    ),
  );
});

/// Mantém a fotografia do mês atual igual ao patrimônio de hoje: a última
/// gravação do mês vale como fechamento (o gráfico de evolução usa estas
/// fotografias). Quem quiser que ela rode faz `ref.watch` neste provider;
/// as telas Início e Patrimônio fazem.
///
/// O app só grava quando o patrimônio muda; a gravação em si pula valores
/// que o mês já tem.
final netWorthSnapshotKeeperProvider = Provider<void>((ref) {
  void recordCurrentMonth(AsyncValue<NetWorth> netWorth) {
    final value = netWorth.value;
    if (value == null) return;
    final month = Month.of(ref.read(clockProvider)());
    unawaited(
      ref
          .read(netWorthSnapshotRepositoryProvider)
          .record(value.snapshotFor(month))
          .onError<Object>(_reportSnapshotFailure),
    );
  }

  ref.listen(netWorthProvider, (_, next) => recordCurrentMonth(next));
  recordCurrentMonth(ref.read(netWorthProvider));
});

/// A fotografia é um extra: se não gravar, a tela segue funcionando; o erro
/// vai para o relatório de erros do Flutter.
void _reportSnapshotFailure(Object error, StackTrace stackTrace) =>
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stackTrace,
        library: 'alicerce_app',
        context: ErrorDescription('ao gravar a fotografia do patrimônio'),
      ),
    );
