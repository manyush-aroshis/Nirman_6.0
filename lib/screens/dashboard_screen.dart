import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/constants.dart';
import '../core/l10n.dart';
import '../core/theme.dart';
import '../models/sensor_reading.dart';
import '../providers/app_state.dart';
import '../widgets/sensor_card.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final r = state.latest;
    final t = context.tr;
    final isConnected = state.demoMode || state.deviceOnline;
    final connectionLabel = state.demoMode
        ? t.t('demo')
        : state.deviceOnline
        ? t.t('connected')
        : t.t('offline');

    return Scaffold(
      appBar: AppBar(
        title: Text(t.t('dashboardTitle')),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Row(
              children: [
                Icon(
                  isConnected ? Icons.wifi : Icons.wifi_off,
                  color: state.demoMode
                      ? Colors.orange
                      : isConnected
                      ? AppTheme.primary
                      : AppTheme.danger,
                ),
                const SizedBox(width: 4),
                Text(
                  connectionLabel,
                  style: TextStyle(
                    color: state.demoMode
                        ? Colors.orange
                        : isConnected
                        ? AppTheme.primary
                        : AppTheme.danger,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await state.refreshHistory();
          await state.refreshNow();
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _headerCard(context, state),
            const SizedBox(height: 16),
            if (r == null)
              _emptyState(
                context,
                state,
                state.demoMode
                    ? t.t('noSensorData')
                    : t.t('backendUnavailable'),
              )
            else ...[
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.15,
                children: [
                  SensorCard(
                    title: t.t('soilMoisture1'),
                    value: r.soil1.toStringAsFixed(1),
                    unit: '%',
                    icon: Icons.grass,
                    color: _soilColor(r.soil1),
                    subtitle: r.soil1 < AppConstants.drySoilThreshold
                        ? t.t('dryNeedsWater')
                        : t.t('ok'),
                  ),
                  SensorCard(
                    title: t.t('soilMoisture2'),
                    value: r.soil2.toStringAsFixed(1),
                    unit: '%',
                    icon: Icons.grass,
                    color: _soilColor(r.soil2),
                    subtitle: r.soil2 < AppConstants.drySoilThreshold
                        ? t.t('dryNeedsWater')
                        : t.t('ok'),
                  ),
                  SensorCard(
                    title: t.t('temperature'),
                    value: r.temperature.toStringAsFixed(1),
                    unit: '°C',
                    icon: Icons.thermostat,
                    color: AppTheme.warning,
                  ),
                  SensorCard(
                    title: t.t('humidity'),
                    value: r.humidity.toStringAsFixed(1),
                    unit: '%',
                    icon: Icons.water_drop_outlined,
                    color: AppTheme.info,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _statusRow(context, r),
              const SizedBox(height: 16),
              _pumpStatusCard(context, state, r),
              const SizedBox(height: 16),
              _modeCard(context, state),
            ],
            if (!state.demoMode &&
                (!state.deviceOnline || state.lastError != null)) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.danger.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      state.lastError == 'cache_failed'
                          ? t.t('cacheSaveFailed')
                          : state.isShowingCachedData
                          ? t.t('usingCachedData')
                          : t.t('backendUnavailable'),
                      style: const TextStyle(
                        color: AppTheme.danger,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 4),
                    TextButton.icon(
                      onPressed: state.refreshNow,
                      icon: const Icon(Icons.refresh),
                      label: Text(t.t('retry')),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _emptyState(BuildContext context, AppState state, String message) {
    final t = context.tr;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 16),
      child: Column(
        children: [
          const Icon(Icons.sensors_off, size: 40, color: Colors.grey),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: state.refreshNow,
            icon: const Icon(Icons.refresh),
            label: Text(t.t('retry')),
          ),
        ],
      ),
    );
  }

  Color _soilColor(double v) {
    if (v < AppConstants.drySoilThreshold) return AppTheme.danger;
    if (v < 50) return AppTheme.warning;
    return AppTheme.primary;
  }

  Widget _headerCard(BuildContext context, AppState state) {
    final t = context.tr;
    return Card(
      color: AppTheme.primary.withValues(alpha: 0.08),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const Icon(Icons.agriculture, size: 40, color: AppTheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.t('liveFieldConditions'),
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    state.latest != null
                        ? '${t.t('lastUpdate')}: ${state.latest!.timeLabel}'
                        : t.t('waitingForData'),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  Text(
                    state.lastSyncedAt == null
                        ? t.t('neverSynced')
                        : '${t.t('lastSync')}: ${DateFormat('dd/MM/yyyy HH:mm').format(state.lastSyncedAt!.toLocal())}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: state.demoMode
                    ? Colors.orange.withValues(alpha: 0.15)
                    : AppTheme.primary.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                state.demoMode ? t.t('demo') : t.t('live'),
                style: TextStyle(
                  color: state.demoMode ? Colors.orange : AppTheme.primary,
                  fontWeight: FontWeight.bold,
                  fontSize: 11,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusRow(BuildContext context, SensorReading r) {
    final t = context.tr;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        StatusPill(
          label: r.pumpOn ? t.t('pumpOnStatus') : t.t('pumpOffStatus'),
          ok: !r.pumpOn,
          icon: Icons.power,
        ),
        StatusPill(
          label: '${t.t('modeLabel')}: ${r.mode}',
          ok: true,
          icon: Icons.settings_suggest,
        ),
      ],
    );
  }

  Widget _pumpStatusCard(
    BuildContext context,
    AppState state,
    SensorReading r,
  ) {
    final t = context.tr;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: (r.pumpOn ? AppTheme.primary : Colors.grey).withValues(
                  alpha: 0.12,
                ),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.water_drop,
                color: r.pumpOn ? AppTheme.primary : Colors.grey,
                size: 28,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.t('waterPump'),
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    r.pumpOn ? t.t('currentlyRunning') : t.t('idle'),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            if (state.isPumpBusy)
              const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            else
              Switch(
                value: r.pumpOn,
                onChanged: state.canControlHardware
                    ? (v) async {
                        final success = await state.setPump(v);
                        if (!success && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(context.tr.t('commandFailed')),
                            ),
                          );
                        }
                      }
                    : null,
              ),
          ],
        ),
      ),
    );
  }

  Widget _modeCard(BuildContext context, AppState state) {
    final t = context.tr;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const Icon(Icons.auto_mode, color: AppTheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.t('irrigationMode'),
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    state.mode == 'auto'
                        ? t.t('modeAutoDesc')
                        : t.t('modeManualDesc'),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            SegmentedButton<String>(
              segments: [
                ButtonSegment(
                  value: 'auto',
                  label: Text(t.t('auto')),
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
                  ? (s) async {
                      final success = await state.setMode(s.first);
                      if (!success && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(context.tr.t('commandFailed')),
                          ),
                        );
                      }
                    }
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
