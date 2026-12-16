import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

void main() {
  const ana = 'pessoa-ana';
  const davi = 'pessoa-davi';

  InsurancePolicy policy({
    required InsuranceType type,
    required int coverageCents,
    String? insuredPersonId,
  }) => InsurancePolicy(
    id: 'apolice-$type-$coverageCents-$insuredPersonId',
    insurer: 'Porto',
    type: type,
    coverage: Money.fromCents(coverageCents),
    premium: Money.zero,
    insuredPersonId: insuredPersonId,
  );

  group('necessidade de cobertura', () {
    test('padrão de vida é a renda mensal vezes 12 vezes os anos', () {
      const need = ProtectionNeed(
        personId: ana,
        lifestyleMonthly: Money.fromCents(600000),
        lifestyleYears: 5,
      );

      expect(need.lifestyle, const Money.fromCents(36000000));
    });

    test('o total soma educação, padrão de vida e sucessão', () {
      const need = ProtectionNeed(
        personId: ana,
        education: Money.fromCents(8000000),
        lifestyleMonthly: Money.fromCents(600000),
        lifestyleYears: 5,
        succession: Money.fromCents(3000000),
      );

      expect(need.total, const Money.fromCents(47000000));
    });

    test('quem nunca configurou não precisa de nada', () {
      expect(const ProtectionNeed.empty(ana).total, Money.zero);
    });

    test('anos de reposição acima de 60 não passam', () {
      const need = ProtectionNeed(personId: ana, lifestyleYears: 61);

      expect(need.problems().keys, [ProtectionNeedField.lifestyleYears]);
    });

    test('valor negativo é recusado, com a mensagem do campo', () {
      const need = ProtectionNeed(
        personId: ana,
        education: Money.fromCents(-1),
      );

      expect(
        need.problems()[ProtectionNeedField.education],
        'O valor não pode ser negativo.',
      );
    });
  });

  group('sugestão de sucessão', () {
    test('15% do patrimônio dividido entre os titulares', () {
      final suggestion = ProtectionNeed.suggestedSuccession(
        assets: const Money.fromCents(100000000),
        holderCount: 2,
      );

      expect(suggestion, const Money.fromCents(7500000));
    });

    test('sem ativos ou sem titulares, não sugere nada', () {
      expect(
        ProtectionNeed.suggestedSuccession(assets: Money.zero, holderCount: 2),
        Money.zero,
      );
      expect(
        ProtectionNeed.suggestedSuccession(
          assets: const Money.fromCents(100),
          holderCount: 0,
        ),
        Money.zero,
      );
    });
  });

  group('cobertura de vida', () {
    final needs = [
      const ProtectionNeed(
        personId: ana,
        education: Money.fromCents(10000000),
        succession: Money.fromCents(5000000),
      ),
      const ProtectionNeed(
        personId: davi,
        lifestyleMonthly: Money.fromCents(500000),
        lifestyleYears: 10,
      ),
    ];
    final policies = [
      policy(
        type: InsuranceType.life,
        coverageCents: 8000000,
        insuredPersonId: ana,
      ),
      policy(
        type: InsuranceType.life,
        coverageCents: 20000000,
        insuredPersonId: davi,
      ),
      policy(
        type: InsuranceType.auto,
        coverageCents: 9000000,
        insuredPersonId: ana,
      ),
    ];

    test('de um titular: só a necessidade e as apólices de vida dele', () {
      final coverage = ProtectionCoverage.of(
        needs: needs,
        policies: policies,
        personId: ana,
      );

      expect(coverage.needed, const Money.fromCents(15000000));
      expect(coverage.currentCover, const Money.fromCents(8000000));
      expect(coverage.gap, const Money.fromCents(7000000));
      expect(coverage.coveredRatio, closeTo(0.5333, 0.0001));
    });

    test('apólice que não é de vida não conta como cobertura', () {
      final coverage = ProtectionCoverage.of(
        needs: needs,
        policies: policies,
        personId: ana,
      );

      expect(coverage.currentCover, isNot(const Money.fromCents(17000000)));
    });

    test('da família: soma os titulares e todas as apólices de vida', () {
      final coverage = ProtectionCoverage.of(needs: needs, policies: policies);

      expect(coverage.education, const Money.fromCents(10000000));
      expect(coverage.lifestyle, const Money.fromCents(60000000));
      expect(coverage.succession, const Money.fromCents(5000000));
      expect(coverage.currentCover, const Money.fromCents(28000000));
      expect(coverage.gap, const Money.fromCents(47000000));
    });

    test('cobertura maior que a necessidade não deixa descoberto', () {
      final coverage = ProtectionCoverage.of(
        needs: const [
          ProtectionNeed(personId: davi, education: Money.fromCents(6000000)),
        ],
        policies: policies,
        personId: davi,
      );

      expect(coverage.needed, const Money.fromCents(6000000));
      expect(coverage.currentCover, const Money.fromCents(20000000));
      expect(coverage.gap, Money.zero);
      expect(coverage.coveredRatio, 1);
    });

    test(
      'a cobertura atual preenche educação, padrão de vida e sucessão, nessa ordem',
      () {
        final coverage = ProtectionCoverage.of(
          needs: needs,
          policies: policies,
        );

        final byBlock = coverage.coveredByBlock;

        // R$ 280 mil de apólices: educação (100 mil) cheia, o resto no padrão
        // de vida (600 mil), e nada sobra para a sucessão.
        expect(byBlock.education, const Money.fromCents(10000000));
        expect(byBlock.lifestyle, const Money.fromCents(18000000));
        expect(byBlock.succession, Money.zero);
      },
    );

    test(
      'cobertura que passa da necessidade cobre os três blocos por inteiro',
      () {
        final coverage = ProtectionCoverage.of(
          needs: needs,
          policies: [
            policy(
              type: InsuranceType.life,
              coverageCents: 90000000,
              insuredPersonId: ana,
            ),
          ],
        );

        final byBlock = coverage.coveredByBlock;

        expect(byBlock.education, coverage.education);
        expect(byBlock.lifestyle, coverage.lifestyle);
        expect(byBlock.succession, coverage.succession);
      },
    );

    test('sem necessidade configurada, não há percentual', () {
      final coverage = ProtectionCoverage.of(
        needs: const [],
        policies: policies,
      );

      expect(coverage.hasNoNeed, isTrue);
      expect(coverage.coveredRatio, 0);
    });
  });

  group('apólice', () {
    test('seguradora em branco não passa', () {
      final draft = InsurancePolicyDraft(insurer: '   ');

      expect(
        draft.problems()[InsurancePolicyField.insurer],
        'Informe a seguradora.',
      );
    });

    test('o rascunho tira espaços e a hora da data de renovação', () {
      final draft = InsurancePolicyDraft(
        insurer: '  SulAmérica ',
        renewalDate: DateTime(2027, 3, 4, 15, 30),
      );

      expect(draft.insurer, 'SulAmérica');
      expect(draft.renewalDate, DateTime(2027, 3, 4));
      expect(draft.isValid, isTrue);
    });

    test('tipo desconhecido gravado vira "Outro"', () {
      expect(InsuranceType.fromCode('pet'), InsuranceType.other);
      expect(InsuranceType.fromCode('vida'), InsuranceType.life);
    });

    test('só a apólice de vida conta na cobertura de vida', () {
      expect(
        policy(type: InsuranceType.life, coverageCents: 1).isLifeInsurance,
        isTrue,
      );
      expect(
        policy(type: InsuranceType.health, coverageCents: 1).isLifeInsurance,
        isFalse,
      );
    });
  });
}
