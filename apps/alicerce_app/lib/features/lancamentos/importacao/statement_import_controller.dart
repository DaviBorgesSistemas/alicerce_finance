import 'package:alicerce_core/alicerce_core.dart';
import 'package:alicerce_data/alicerce_data.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/session/repositories.dart';
import '../../contas/contas_providers.dart';
import '../../familia/people_provider.dart';
import '../lancamentos_providers.dart';
import 'statement_file_picker.dart';

/// Em que ponto da importação o painel está.
sealed class ImportStep {
  const ImportStep();
}

/// Falta escolher o destino e o arquivo.
final class ChoosingFile extends ImportStep {
  const ChoosingFile();
}

final class ReadingFile extends ImportStep {
  const ReadingFile();
}

/// O arquivo foi lido, mas cita contas que não estão cadastradas, ou não diz
/// a conta e ainda não há destino: o usuário precisa informá-las.
final class MissingAccounts extends ImportStep {
  const MissingAccounts({
    required this.file,
    required this.hints,
    required this.entriesWithoutAccountCount,
    required this.suggestedInstitution,
    required this.people,
  });

  final PickedStatementFile file;

  /// Contas citadas no arquivo e ainda sem correspondente no Alicerce.
  final List<StatementAccountHint> hints;

  /// Lançamentos que não dizem a conta e vão para a conta padrão.
  final int entriesWithoutAccountCount;

  /// O banco do extrato, pelo formato do arquivo; `null` se não deu para
  /// saber.
  final String? suggestedInstitution;
  final List<Person> people;
}

/// O que o usuário decidiu sobre as contas de [MissingAccounts].
@immutable
final class ImportAccountsChoice {
  const ImportAccountsChoice({
    required this.defaultMeans,
    required this.meansByHint,
  });

  /// `null` só quando todos os lançamentos dizem a conta.
  final PaymentMeans? defaultMeans;
  final Map<StatementAccountHint, PaymentMeans> meansByHint;
}

/// O arquivo foi lido: o usuário confere a prévia antes de importar.
final class ReviewingFile extends ImportStep {
  const ReviewingFile({
    required this.file,
    required this.fileSha256,
    required this.reading,
    required this.entriesByMeans,
    required this.preview,
  });

  final PickedStatementFile file;
  final String fileSha256;
  final StatementReading reading;
  final EntriesByMeans entriesByMeans;
  final StatementImportPreview preview;

  bool get canImport => preview.newCount > 0 || preview.correctedCount > 0;
}

@immutable
final class StatementImportState {
  const StatementImportState({
    this.means,
    this.meansByHint = const {},
    this.invertSigns = false,
    this.step = const ChoosingFile(),
    this.errorMessage,
    this.isImporting = false,
  });

  /// Conta ou cartão que recebe os lançamentos que não dizem a conta.
  final PaymentMeans? means;

  /// Destino de cada conta citada no arquivo, escolhido pelo usuário.
  final Map<StatementAccountHint, PaymentMeans> meansByHint;
  final bool invertSigns;
  final ImportStep step;

  /// Último problema, em linguagem simples, para mostrar no painel.
  final String? errorMessage;
  final bool isImporting;

  StatementImportState copyWith({
    PaymentMeans? means,
    Map<StatementAccountHint, PaymentMeans>? meansByHint,
    bool? invertSigns,
    ImportStep? step,
    String? errorMessage,
    bool clearError = false,
    bool? isImporting,
  }) => StatementImportState(
    means: means ?? this.means,
    meansByHint: meansByHint ?? this.meansByHint,
    invertSigns: invertSigns ?? this.invertSigns,
    step: step ?? this.step,
    errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    isImporting: isImporting ?? this.isImporting,
  );
}

final statementImportControllerProvider =
    NotifierProvider.autoDispose<
      StatementImportController,
      StatementImportState
    >(StatementImportController.new);

/// Conduz a importação de um extrato: escolher o arquivo, ler, mostrar a
/// prévia e gravar. O estado some quando o painel fecha.
class StatementImportController extends Notifier<StatementImportState> {
  @override
  StatementImportState build() {
    // Mantém as duas listas carregadas para casar as contas do arquivo.
    ref.listen(accountsProvider, (_, _) {});
    ref.listen(peopleProvider, (_, _) {});
    // Com uma só conta ou cartão, não há o que escolher.
    final options = ref.read(paymentMeansOptionsProvider).value ?? const [];
    return StatementImportState(
      means: options.length == 1 ? options.single.means : null,
    );
  }

  /// Muda o destino; com um arquivo aberto, lê de novo, porque conta e
  /// cartão trazem os valores em sinais diferentes.
  Future<void> selectMeans(PaymentMeans means) async {
    state = state.copyWith(means: means);
    if (state.step case final ReviewingFile review) {
      await _read(review.file);
    }
  }

  Future<void> setInvertSigns({required bool isInverted}) async {
    state = state.copyWith(invertSigns: isInverted);
    if (state.step case final ReviewingFile review) {
      await _read(review.file);
    }
  }

  /// Segue com as contas que o usuário informou em [MissingAccounts].
  Future<void> useAccounts(ImportAccountsChoice choice) async {
    final step = state.step;
    if (step is! MissingAccounts) return;
    state = state.copyWith(
      means: choice.defaultMeans,
      meansByHint: {...state.meansByHint, ...choice.meansByHint},
    );
    await _read(step.file);
  }

  /// Abre o seletor de arquivos e lê o escolhido.
  Future<void> pickFile() async {
    final PickedStatementFile? file;
    try {
      file = await ref.read(statementFilePickerProvider)();
    } on StatementFileFailure catch (failure) {
      if (ref.mounted) state = state.copyWith(errorMessage: failure.message);
      return;
    } on Object {
      if (ref.mounted) {
        state = state.copyWith(
          errorMessage: 'Não foi possível abrir o arquivo. Tente de novo.',
        );
      }
      return;
    }
    if (file == null || !ref.mounted) return;
    await _read(file);
  }

  /// Volta a escolher outro arquivo, mantendo o destino.
  void discardFile() =>
      state = state.copyWith(step: const ChoosingFile(), clearError: true);

  /// Grava os lançamentos novos. Devolve o resultado, ou `null` se falhar
  /// (a mensagem fica em [StatementImportState.errorMessage]).
  Future<StatementImportResult?> confirm() async {
    final review = state.step;
    if (review is! ReviewingFile || state.isImporting) return null;
    state = state.copyWith(isImporting: true, clearError: true);
    try {
      return await ref
          .read(statementImportRepositoryProvider)
          .import(
            entriesByMeans: review.entriesByMeans,
            source: review.reading.source,
            cardPeriod: review.reading.cardPeriod,
            fileName: review.file.name,
            fileSha256: review.fileSha256,
          );
    } on Object {
      if (ref.mounted) {
        state = state.copyWith(
          errorMessage:
              'Não foi possível importar. Nenhum lançamento foi gravado; '
              'tente de novo.',
        );
      }
      return null;
    } finally {
      if (ref.mounted) state = state.copyWith(isImporting: false);
    }
  }

  Future<void> _read(PickedStatementFile file) async {
    final means = state.means;
    state = state.copyWith(step: const ReadingFile(), clearError: true);
    // Deixa o "Lendo o extrato…" aparecer antes do trabalho de leitura.
    await Future<void>.delayed(Duration.zero);
    try {
      final reading = ref
          .read(statementReaderProvider)
          .read(
            file.bytes,
            fileName: file.name,
            isForCreditCard: means is CardMeans,
            invertSigns: state.invertSigns,
          );
      final accounts = await ref.read(accountsProvider.future);
      final people = await ref.read(peopleProvider.future);
      if (!ref.mounted) return;
      final meansByHint = _meansByHint(reading, accounts, people);
      final missingHints = [
        for (final hint in reading.accountHints)
          if (!meansByHint.containsKey(hint)) hint,
      ];
      final isDefaultMissing =
          means == null && reading.entriesWithoutAccountCount > 0;
      if (missingHints.isNotEmpty || isDefaultMissing) {
        state = state.copyWith(
          step: MissingAccounts(
            file: file,
            hints: missingHints,
            entriesWithoutAccountCount: reading.entriesWithoutAccountCount,
            suggestedInstitution: _institutionOfProfile(reading.profileName),
            people: people,
          ),
        );
        return;
      }

      final entriesByMeans = splitByAccount(
        reading.entries,
        defaultMeans: means,
        meansByHint: meansByHint,
      );
      final fileSha256 = statementFileSha256(file.bytes);
      final preview = await ref
          .read(statementImportRepositoryProvider)
          .preview(
            entriesByMeans,
            cardPeriod: reading.cardPeriod,
            fileSha256: fileSha256,
          );
      if (!ref.mounted) return;
      state = state.copyWith(
        step: ReviewingFile(
          file: file,
          fileSha256: fileSha256,
          reading: reading,
          entriesByMeans: entriesByMeans,
          preview: preview,
        ),
      );
    } on StatementFileFailure catch (failure) {
      _backToChoosing(failure.message);
    } on Object {
      _backToChoosing('Não foi possível ler o arquivo. Tente de novo.');
    }
  }

  /// Destino das contas citadas no arquivo: o que o usuário escolheu ou a
  /// conta cadastrada que corresponde.
  Map<StatementAccountHint, PaymentMeans> _meansByHint(
    StatementReading reading,
    List<Account> accounts,
    List<Person> people,
  ) {
    final found = <StatementAccountHint, PaymentMeans>{};
    for (final hint in reading.accountHints) {
      final account = hint.findAccount(accounts, people);
      final means =
          state.meansByHint[hint] ??
          (account == null ? null : AccountMeans(account.id));
      if (means != null) found[hint] = means;
    }
    return found;
  }

  /// "Nubank (conta)" → "Nubank".
  static String? _institutionOfProfile(String profileName) =>
      knownInstitutionName(profileName.split('(').first);

  void _backToChoosing(String message) {
    if (!ref.mounted) return;
    state = state.copyWith(step: const ChoosingFile(), errorMessage: message);
  }
}
