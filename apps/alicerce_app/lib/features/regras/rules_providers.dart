import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/session/repositories.dart';

/// Regras de categorização da família, atualizadas a cada mudança.
final categorizationRulesProvider = StreamProvider<List<CategorizationRule>>(
  (ref) => ref.watch(categorizationRuleRepositoryProvider).watchAll(),
);
