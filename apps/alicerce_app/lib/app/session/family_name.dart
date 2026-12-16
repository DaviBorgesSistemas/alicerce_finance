import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/familia/family_providers.dart';
import 'session.dart';

/// O nome da família para a saudação e o menu: o do banco, que muda na hora
/// quando o Perfil o troca; enquanto ele não chega (ou se a leitura falhar),
/// o da sessão. Vazio com o app bloqueado.
final familyNameProvider = Provider<String>((ref) {
  final session = ref.watch(sessionProvider);
  if (session is! Unlocked) return '';
  return ref.watch(householdNameProvider).value ?? session.household.name;
});
