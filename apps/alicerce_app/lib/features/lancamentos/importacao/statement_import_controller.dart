import 'package:alicerce_core/alicerce_core.dart';
import 'package:alicerce_data/alicerce_data.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/session/repositories.dart';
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

/// O arquivo foi lido: o usuário confere a prévia antes de importar.
final class ReviewingFile extends ImportStep {
  const ReviewingFile({
    required this.file,
    required this.fileSha256,
    required this.reading,
    required this.preview,
  });

  final PickedStatementFile file;
  final String fileSha256;
  final StatementReading reading;
  final StatementImportPreview preview;

  bool get canImport => preview.newCount > 0;
}

@immutable
final class StatementImportState {
  const StatementImportState({
    this.means,
    this.invertSigns = false,
    this.step = const ChoosingFile(),
    this.errorMessage,
    this.isImporting = false,
  });

  /// Conta ou cartão que recebe os lançamentos.
  final PaymentMeans? means;
  final bool invertSigns;
  final ImportStep step;

  /// Último problema, em linguagem simples, para mostrar no painel.
  final String? errorMessage;
  final bool isImporting;

  StatementImportState copyWith({
    PaymentMeans? means,
    bool? invertSigns,
    ImportStep? step,
    String? errorMessage,
    bool clearError = false,
    bool? isImporting,
  }) => StatementImportState(
    means: means ?? this.means,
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

  /// Abre o seletor de arquivos e lê o escolhido.
  Future<void> pickFile() async {
    if (state.means == null) return;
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
    final means = state.means;
    if (review is! ReviewingFile || means == null || state.isImporting) {
      return null;
    }
    state = state.copyWith(isImporting: true, clearError: true);
    try {
      return await ref
          .read(statementImportRepositoryProvider)
          .import(
            means: means,
            source: review.reading.source,
            entries: review.reading.entries,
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
    if (means == null) return;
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
      final fileSha256 = statementFileSha256(file.bytes);
      final preview = await ref
          .read(statementImportRepositoryProvider)
          .preview(means, reading.entries, fileSha256: fileSha256);
      if (!ref.mounted) return;
      state = state.copyWith(
        step: ReviewingFile(
          file: file,
          fileSha256: fileSha256,
          reading: reading,
          preview: preview,
        ),
      );
    } on StatementFileFailure catch (failure) {
      _backToChoosing(failure.message);
    } on Object {
      _backToChoosing('Não foi possível ler o arquivo. Tente de novo.');
    }
  }

  void _backToChoosing(String message) {
    if (!ref.mounted) return;
    state = state.copyWith(step: const ChoosingFile(), errorMessage: message);
  }
}
