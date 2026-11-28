import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../core/l10n.dart';
import '../core/theme.dart';
import '../providers/app_state.dart';

class AlertsScreen extends StatelessWidget {
  const AlertsScreen({super.key});

  Color _color(String s) {
    switch (s) {
      case 'danger':
        return AppTheme.danger;
      case 'warning':
        return AppTheme.warning;
      default:
        return AppTheme.info;
    }
  }

  IconData _icon(String s) {
    switch (s) {
      case 'danger':
        return Icons.error;
      case 'warning':
        return Icons.warning_amber;
      default:
        return Icons.info;
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final t = context.tr;
    return Scaffold(
      appBar: AppBar(
        title: Text(t.t('alertsTitle')),
        actions: [
          if (state.alerts.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep),
              onPressed: () => state.clearAlerts(),
              tooltip: t.t('clearAll'),
            ),
        ],
      ),
      body: state.alerts.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.check_circle, size: 64, color: AppTheme.primary),
                  const SizedBox(height: 12),
                  Text(t.t('noAlerts')),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: state.alerts.length,
              itemBuilder: (context, i) {
                final a = state.alerts[i];
                final color = _color(a.severity);
                final title = a.key != null ? t.t(a.key!) : a.title;
                final msgKey = switch (a.key) {
                  'alertDryTitle' => 'alertDryMsg',
                  'alertTankTitle' => 'alertTankMsg',
                  'alertOfflineTitle' => 'alertOfflineMsg',
                  'alertPumpBlockedTitle' => 'alertPumpBlockedMsg',
                  _ => null,
                };
                final message = (msgKey != null) ? t.t(msgKey) : a.message;
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: color.withValues(alpha: 0.15),
                      child: Icon(_icon(a.severity), color: color),
                    ),
                    title: Text(title, style: TextStyle(fontWeight: a.read ? FontWeight.normal : FontWeight.bold)),
                    subtitle: Text('$message\n${DateFormat('dd MMM, HH:mm').format(a.timestamp)}'),
                    isThreeLine: true,
                    trailing: a.read
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.mark_email_read),
                            tooltip: t.t('markRead'),
                            onPressed: () => state.markAlertRead(a.id),
                          ),
                  ),
                );
              },
            ),
    );
  }
}