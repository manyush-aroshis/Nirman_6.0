import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/constants.dart';
import '../core/l10n.dart';
import '../core/theme.dart';
import '../models/command_log.dart';
import '../providers/app_state.dart';

class ControlScreen extends StatefulWidget {
  const ControlScreen({super.key});

  @override
  State<ControlScreen> createState() => _ControlScreenState();
}

class _ControlScreenState extends State<ControlScreen> {
  final _ctrl = TextEditingController();
  bool _sending = false;

  static const _presets = [
    'PUMP ON',
    'PUMP OFF',
    'MODE AUTO',
    'MODE MANUAL',
    'STATUS',
    'SET THRESHOLD 30',
  ];

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _send(AppState state) async {
    final cmd = _ctrl.text.trim();
    if (cmd.isEmpty || _sending) return;
    setState(() => _sending = true);
    await state.sendCommand(cmd);
    if (mounted) setState(() => _sending = false);
    _ctrl.clear();
  }

  Future<void> _setPump(AppState state, bool on) async {
    final success = await state.setPump(on);
    if (!success && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.tr.t('commandFailed'))));
    }
  }

  Future<void> _setMode(AppState state, String mode) async {
    final success = await state.setMode(mode);
    if (!success && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.tr.t('commandFailed'))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final t = context.tr;
    final r = state.latest;
    final tankOk = r?.tankOk ?? false;
    final pumpOn = r?.pumpOn ?? false;

    return Scaffold(
      appBar: AppBar(title: Text(t.t('controlTitle'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Manual command card first (hardware integration)
          Card(
            color: AppTheme.info.withValues(alpha: 0.06),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.keyboard_command_key,
                        color: AppTheme.info,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        t.t('manualMode'),
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    t.t('manualModeDesc'),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  if (!state.canControlHardware) ...[
                    const SizedBox(height: 8),
                    Text(
                      t.t('offlineHardwareDisabled'),
                      style: const TextStyle(color: AppTheme.danger),
                    ),
                    TextButton.icon(
                      onPressed: state.refreshNow,
                      icon: const Icon(Icons.refresh),
                      label: Text(t.t('retry')),
                    ),
                  ],
                  const SizedBox(height: 12),
                  TextField(
                    controller: _ctrl,
                    enabled: state.canControlHardware,
                    decoration: InputDecoration(
                      labelText: t.t('manualCommand'),
                      hintText: t.t('commandHint'),
                      border: const OutlineInputBorder(),
                      prefixIcon: const Icon(Icons.terminal),
                    ),
                    onSubmitted: (_) => _send(state),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: _presets
                        .map(
                          (p) => ActionChip(
                            label: Text(
                              p,
                              style: const TextStyle(fontSize: 11),
                            ),
                            onPressed: state.canControlHardware
                                ? () => setState(() => _ctrl.text = p)
                                : null,
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      ElevatedButton.icon(
                        onPressed: _sending || !state.canControlHardware
                            ? null
                            : () => _send(state),
                        icon: _sending
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.send),
                        label: Text(t.t('send')),
                      ),
                      const SizedBox(width: 8),
                      if (state.commandLog.isNotEmpty)
                        TextButton(
                          onPressed: () => state.clearCommandLog(),
                          child: Text(t.t('clearAlerts')),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    state.demoMode
                        ? t.t('demoCommandsSimulated')
                        : t.t('hardwareNote'),
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(fontStyle: FontStyle.italic),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    t.t('commandLog'),
                    style: Theme.of(context).textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  if (state.commandLog.isEmpty)
                    Text(
                      t.t('noCommands'),
                      style: Theme.of(context).textTheme.bodySmall,
                    )
                  else
                    ...state.commandLog
                        .take(8)
                        .map((e) => _logTile(context, e)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            color: pumpOn ? AppTheme.primary.withValues(alpha: 0.08) : null,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Icon(
                    Icons.water_drop,
                    size: 64,
                    color: pumpOn ? AppTheme.primary : Colors.grey,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    pumpOn ? t.t('pumpRunningTitle') : t.t('pumpOffTitle'),
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ElevatedButton.icon(
                        onPressed:
                            (!tankOk ||
                                state.isPumpBusy ||
                                !state.canControlHardware)
                            ? null
                            : () => _setPump(state, true),
                        icon: const Icon(Icons.play_arrow),
                        label: Text(t.t('btnPumpOn')),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primary,
                          foregroundColor: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton.icon(
                        onPressed: state.isPumpBusy || !state.canControlHardware
                            ? null
                            : () => _setPump(state, false),
                        icon: const Icon(Icons.stop),
                        label: Text(t.t('btnPumpOff')),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.danger,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  if (r != null && !tankOk) ...[
                    const SizedBox(height: 8),
                    Text(
                      t.t('pumpBlocked'),
                      style: const TextStyle(color: AppTheme.danger),
                    ),
                  ],
                  if (state.isPumpBusy) ...[
                    const SizedBox(height: 12),
                    const CircularProgressIndicator(),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.t('irrigationMode'),
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<String>(
                    segments: [
                      ButtonSegment(
                        value: 'auto',
                        label: Text(t.t('automatic')),
                        icon: const Icon(Icons.auto_awesome),
                      ),
                      ButtonSegment(
                        value: 'manual',
                        label: Text(t.t('manual')),
                        icon: const Icon(Icons.touch_app),
                      ),
                    ],
                    selected: {state.mode},
                    onSelectionChanged: state.canControlHardware
                        ? (s) => _setMode(state, s.first)
                        : null,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    state.mode == 'auto' ? t.t('autoDesc') : t.t('manualDesc'),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.t('safetyConditions'),
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  _safetyRow(
                    Icons.grass,
                    t.t('avgSoilMoisture'),
                    r != null ? '${r.avgSoil.toStringAsFixed(1)}%' : '--',
                    (r?.avgSoil ?? 100) >= AppConstants.drySoilThreshold,
                  ),
                  _safetyRow(
                    Icons.wifi,
                    t.t('deviceStatus'),
                    state.demoMode
                        ? t.t('demo')
                        : state.deviceOnline
                        ? t.t('connected')
                        : t.t('offline'),
                    state.demoMode || state.deviceOnline,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    t.t('safetyNote'),
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(fontStyle: FontStyle.italic),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.t('quickActions'),
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      ActionChip(
                        label: Text(t.t('refresh')),
                        avatar: const Icon(Icons.refresh, size: 18),
                        onPressed: () => state.refreshNow(),
                      ),
                      ActionChip(
                        label: Text(t.t('clearAlerts')),
                        avatar: const Icon(Icons.clear_all, size: 18),
                        onPressed: () => state.clearAlerts(),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _logTile(BuildContext context, CommandLogEntry e) {
    final t = context.tr;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: (e.success ? AppTheme.primary : AppTheme.danger).withValues(
            alpha: 0.07,
          ),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              e.success ? Icons.check_circle : Icons.error,
              size: 16,
              color: e.success ? AppTheme.primary : AppTheme.danger,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    e.command,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                  if (e.simulated)
                    Text(
                      t.t('simulated'),
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  Text(
                    '${t.t('response')}: ${e.response == 'offlineCommandNotSent' ? t.t(e.response) : e.response}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            Text(
              '${e.timestamp.hour.toString().padLeft(2, '0')}:${e.timestamp.minute.toString().padLeft(2, '0')}',
              style: const TextStyle(fontSize: 10, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  Widget _safetyRow(IconData icon, String label, String value, bool ok) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 20, color: ok ? AppTheme.primary : AppTheme.danger),
          const SizedBox(width: 10),
          Expanded(child: Text(label)),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: ok ? AppTheme.primary : AppTheme.danger,
            ),
          ),
        ],
      ),
    );
  }
}
