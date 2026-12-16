import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/session/repositories.dart';

/// Os ids das dicas de primeiro uso que o usuário já dispensou.
final dismissedTipIdsProvider = StreamProvider<Set<String>>(
  (ref) => ref.watch(firstUseTipsRepositoryProvider).watchDismissedTipIds(),
);
