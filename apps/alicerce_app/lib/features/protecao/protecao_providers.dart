import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/session/repositories.dart';
import '../../app/state/when_all_loaded.dart';
import '../familia/people_provider.dart';
import '../patrimonio/patrimonio_providers.dart';

/// Apólices da família, atualizadas a cada gravação.
final insurancePoliciesProvider = StreamProvider<List<InsurancePolicy>>(
  (ref) => ref.watch(insurancePolicyRepositoryProvider).watchAll(),
);

/// Necessidades de cobertura já configuradas, atualizadas a cada gravação.
final protectionNeedsProvider = StreamProvider<List<ProtectionNeed>>(
  (ref) => ref.watch(protectionNeedRepositoryProvider).watchAll(),
);

/// Qual aba da tela Proteção está aberta: o id do titular, ou `null` para a
/// visão da família. Continua igual ao sair e voltar para a tela; não grava
/// nada.
final protectionTabProvider =
    NotifierProvider<ProtectionTabController, String?>(
      ProtectionTabController.new,
    );

class ProtectionTabController extends Notifier<String?> {
  @override
  String? build() => null;

  void show(String? holderId) => state = holderId;
}

/// Tudo o que a tela Proteção mostra para a aba aberta, já calculado.
final class ProtectionView {
  const ProtectionView({
    required this.holders,
    required this.selectedHolder,
    required this.coverage,
    required this.selectedNeed,
    required this.policies,
    required this.personNames,
    required this.suggestedSuccession,
  });

  /// Titulares da família, uma aba cada.
  final List<Person> holders;

  /// O titular da aba aberta; `null` = visão da família.
  final Person? selectedHolder;

  final ProtectionCoverage coverage;

  /// A necessidade do titular da aba (vazia se ainda não configurou); `null`
  /// na visão da família.
  final ProtectionNeed? selectedNeed;

  /// Apólices da aba: todas na família, as do titular na aba dele.
  final List<InsurancePolicy> policies;

  /// Nome de cada pessoa, para escrever o segurado de cada apólice.
  final Map<String, String> personNames;

  /// Sugestão de custos de sucessão para um titular (PRO-03); zero se ainda
  /// não há ativos.
  final Money suggestedSuccession;

  bool get isFamilyView => selectedHolder == null;

  /// "Ana", "Família": quem a apólice segura.
  String insuredNameOf(InsurancePolicy policy) =>
      personNames[policy.insuredPersonId] ?? 'Toda a família';
}

/// A tela Proteção da aba aberta. O patrimônio só alimenta a sugestão de
/// sucessão: se ele não carregar, a tela segue sem a sugestão.
final protectionViewProvider = Provider<AsyncValue<ProtectionView>>((ref) {
  final people = ref.watch(peopleProvider);
  final needs = ref.watch(protectionNeedsProvider);
  final policies = ref.watch(insurancePoliciesProvider);
  final tab = ref.watch(protectionTabProvider);
  final assets = ref.watch(netWorthProvider).value?.assets ?? Money.zero;
  return whenAllLoaded([people, needs, policies], () {
    final holders = [
      for (final person in people.requireValue)
        if (person.isHolder) person,
    ];
    final selectedHolder = holders
        .where((holder) => holder.id == tab)
        .firstOrNull;
    final allNeeds = needs.requireValue;
    final allPolicies = policies.requireValue;
    return ProtectionView(
      holders: holders,
      selectedHolder: selectedHolder,
      coverage: ProtectionCoverage.of(
        needs: allNeeds,
        policies: allPolicies,
        personId: selectedHolder?.id,
      ),
      selectedNeed: selectedHolder == null
          ? null
          : allNeeds
                    .where((need) => need.personId == selectedHolder.id)
                    .firstOrNull ??
                ProtectionNeed.empty(selectedHolder.id),
      policies: [
        for (final policy in allPolicies)
          if (selectedHolder == null ||
              policy.insuredPersonId == selectedHolder.id)
            policy,
      ],
      personNames: {
        for (final person in people.requireValue) person.id: person.name,
      },
      suggestedSuccession: ProtectionNeed.suggestedSuccession(
        assets: assets,
        holderCount: holders.length,
      ),
    );
  });
});

/// "Tentar de novo" depois de um erro: lê de novo tudo o que a tela usa.
void retryProtection(WidgetRef ref) => ref
  ..invalidate(peopleProvider)
  ..invalidate(protectionNeedsProvider)
  ..invalidate(insurancePoliciesProvider);
