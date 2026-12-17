import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../ui/format/formatters.dart';
import '../../../../ui/summary_box.dart';
import '../../payment_means_option.dart';

/// Quantos lançamentos do arquivo vão para cada conta ou cartão.
class ImportDestinationsSummary extends StatelessWidget {
  const ImportDestinationsSummary({
    super.key,
    required this.entriesByMeans,
    required this.options,
  });

  final EntriesByMeans entriesByMeans;
  final List<PaymentMeansOption> options;

  @override
  Widget build(BuildContext context) {
    return SummaryBox(
      lines: [
        for (final MapEntry(key: means, value: entries)
            in entriesByMeans.entries)
          (
            label: findPaymentMeansOption(options, means)?.label ?? 'Conta',
            value: Text(
              Formatters.count(entries.length, 'lançamento', 'lançamentos'),
            ),
          ),
      ],
    );
  }
}
