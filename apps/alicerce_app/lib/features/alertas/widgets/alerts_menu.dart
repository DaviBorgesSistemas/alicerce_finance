import 'dart:math';

import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/navigation/destinations.dart';
import '../../../app/session/repositories.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_sizes.dart';
import '../../../app/theme/app_typography.dart';
import '../../agenda/agenda_providers.dart';
import '../alert_actions.dart';
import '../alert_providers.dart';
import '../alert_texts.dart';

/// O sino da barra superior: a contagem de alertas que pedem atenção e, ao
/// clicar, a lista com a ação de cada um. Também liga e desliga o aviso pelo
/// Windows.
class AlertsMenu extends ConsumerWidget {
  const AlertsMenu({super.key});

  static const _menuWidth = 400.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final alerts = ref.watch(appAlertsProvider);
    final attentionCount = ref.watch(attentionAlertCountProvider);
    final today = ref.watch(todayProvider);
    final isSystemEnabled =
        ref.watch(notificationSettingsProvider).value?.isSystemEnabled ?? true;
    final actions = AlertActions(context, ref);
    // No celular o menu ocupa a tela, com uma folga nas laterais.
    final menuWidth = min(_menuWidth, MediaQuery.sizeOf(context).width - 24);

    return MenuAnchor(
      alignmentOffset: const Offset(0, 8),
      style: MenuStyle(
        minimumSize: WidgetStatePropertyAll(Size(menuWidth, 0)),
        maximumSize: WidgetStatePropertyAll(Size(menuWidth, 560)),
      ),
      menuChildren: [
        ..._alertItems(context, alerts, today, actions),
        const Divider(height: 1),
        MenuItemButton(
          leadingIcon: const Icon(LucideIcons.calendar, size: 18),
          onPressed: () => actions.goTo(Destination.agenda),
          child: const Text('Ver agenda'),
        ),
        CheckboxMenuButton(
          value: isSystemEnabled,
          onChanged: (value) => ref
              .read(notificationSettingsRepositoryProvider)
              .saveSystemEnabled(isEnabled: value ?? true),
          child: const Text('Avisar também pelo Windows'),
        ),
      ],
      builder: (context, controller, _) => Semantics(
        label: _tooltip(attentionCount),
        child: IconButton(
          tooltip: _tooltip(attentionCount),
          onPressed: () =>
              controller.isOpen ? controller.close() : controller.open(),
          icon: Badge.count(
            count: attentionCount,
            isLabelVisible: attentionCount > 0,
            backgroundColor: colors.negative,
            child: const Icon(LucideIcons.bell, size: 19),
          ),
          style: IconButton.styleFrom(
            fixedSize: const Size.square(AppSizes.minimumTapTarget),
            backgroundColor: colors.surface,
            foregroundColor: colors.ink2,
            side: BorderSide(color: colors.line2),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
            ),
          ),
        ),
      ),
    );
  }

  static String _tooltip(int count) => switch (count) {
    0 => 'Sem alertas',
    1 => '1 alerta',
    _ => '$count alertas',
  };

  List<Widget> _alertItems(
    BuildContext context,
    AsyncValue<List<AppAlert>> alerts,
    DateTime today,
    AlertActions actions,
  ) {
    final mutedStyle = AppTypography.body().copyWith(
      color: context.colors.muted,
    );
    return switch (alerts) {
      AsyncError() => [
        _MessageItem(
          'Não foi possível calcular os alertas. Feche e abra o app de novo.',
          style: mutedStyle,
        ),
      ],
      AsyncData(:final value) when value.isEmpty => [
        _MessageItem('Tudo em dia. Nenhum alerta agora.', style: mutedStyle),
      ],
      AsyncData(:final value) => [
        for (final alert in value)
          _AlertItem(
            alert: alert,
            today: today,
            onPressed: () => actions.open(alert),
          ),
      ],
      _ => [_MessageItem('Carregando alertas…', style: mutedStyle)],
    };
  }
}

/// Uma linha de texto sem ação (lista vazia, carregando, erro).
class _MessageItem extends StatelessWidget {
  const _MessageItem(this.text, {required this.style});

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Text(text, style: style),
    );
  }
}

class _AlertItem extends StatelessWidget {
  const _AlertItem({
    required this.alert,
    required this.today,
    required this.onPressed,
  });

  final AppAlert alert;
  final DateTime today;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final message = AlertTexts.message(alert, today: today);
    final severityColor = switch (alert.severity) {
      AlertSeverity.critical => colors.negative,
      AlertSeverity.warning => colors.warning,
      AlertSeverity.info => colors.muted,
    };
    return Semantics(
      label: '${AlertTexts.severityLabel(alert.severity)}: $message',
      excludeSemantics: true,
      button: true,
      onTap: onPressed,
      child: MenuItemButton(
        onPressed: onPressed,
        leadingIcon: Icon(
          AlertTexts.icon(alert),
          size: 18,
          color: severityColor,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: min(320, MediaQuery.sizeOf(context).width - 104),
          ),
          child: Text(message, maxLines: 3, overflow: TextOverflow.ellipsis),
        ),
      ),
    );
  }
}
