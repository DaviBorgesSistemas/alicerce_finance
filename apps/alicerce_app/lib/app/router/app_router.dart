import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/agenda/agenda_page.dart';
import '../../features/contas/contas_page.dart';
import '../../features/categorias/categorias_page.dart';
import '../../features/futuro/futuro_page.dart';
import '../../features/patrimonio/patrimonio_page.dart';
import '../../features/plano/plano_page.dart';
import '../../features/protecao/protecao_page.dart';
import '../../features/regras/regras_page.dart';
import '../../features/relatorios/relatorios_page.dart';
import '../../features/familia/family_setup_page.dart';
import '../../features/inicio/inicio_page.dart';
import '../../features/investimentos/investimentos_page.dart';
import '../../features/lancamentos/lancamentos_page.dart';
import '../../features/senha/create_password_page.dart';
import '../../features/senha/unlock_page.dart';
import '../navigation/destinations.dart';
import '../session/session.dart';
import '../shell/app_shell.dart';

/// Rotas fora do menu.
abstract final class AuthRoutes {
  static const createPassword = '/criar-senha';
  static const unlock = '/abrir';
  static const familySetup = '/familia';
}

/// Rotas do app. Quem decide entre as telas de senha, de família e o app é
/// o estado da sessão ([sessionProvider]): mudou a sessão, a rota acompanha.
final routerProvider = Provider<GoRouter>((ref) {
  final sessionChanges = ValueNotifier(0);
  ref.listen(sessionProvider, (_, _) => sessionChanges.value++);
  ref.onDispose(sessionChanges.dispose);

  return GoRouter(
    initialLocation: Destination.inicio.path,
    refreshListenable: sessionChanges,
    redirect: (context, state) =>
        _redirect(ref.read(sessionProvider), state.matchedLocation),
    routes: [
      GoRoute(
        path: AuthRoutes.createPassword,
        builder: (_, _) => const CreatePasswordPage(),
      ),
      GoRoute(path: AuthRoutes.unlock, builder: (_, _) => const UnlockPage()),
      GoRoute(
        path: AuthRoutes.familySetup,
        builder: (_, _) => const FamilySetupPage(),
      ),
      ShellRoute(
        builder: (context, state, child) =>
            AppShell(location: state.matchedLocation, child: child),
        routes: [
          for (final destination in Destination.values)
            GoRoute(
              path: destination.path,
              pageBuilder: (_, _) =>
                  NoTransitionPage(child: _pageFor(destination)),
            ),
          // Subtela de Categorias: o menu continua marcando Categorias.
          GoRoute(
            path: RegrasPage.path,
            pageBuilder: (_, _) => const NoTransitionPage(child: RegrasPage()),
          ),
        ],
      ),
    ],
  );
});

/// A tela de cada item do menu.
Widget _pageFor(Destination destination) => switch (destination) {
  Destination.inicio => const InicioPage(),
  Destination.lancamentos => const LancamentosPage(),
  Destination.contas => const ContasPage(),
  Destination.plano => const PlanoPage(),
  Destination.futuro => const FuturoPage(),
  Destination.patrimonio => const PatrimonioPage(),
  Destination.investimentos => const InvestimentosPage(),
  Destination.protecao => const ProtecaoPage(),
  Destination.agenda => const AgendaPage(),
  Destination.relatorios => const RelatoriosPage(),
  Destination.categorias => const CategoriasPage(),
};

/// Para onde ir, dado o estado da sessão; `null` = fica onde está.
String? _redirect(SessionState session, String location) {
  final required = switch (session) {
    NeedsPassword() => AuthRoutes.createPassword,
    Locked() => AuthRoutes.unlock,
    NeedsFamily() => AuthRoutes.familySetup,
    Unlocked() => null,
  };
  if (required != null) return location == required ? null : required;

  final isAuthRoute =
      location == AuthRoutes.createPassword ||
      location == AuthRoutes.unlock ||
      location == AuthRoutes.familySetup;
  return isAuthRoute ? Destination.inicio.path : null;
}
