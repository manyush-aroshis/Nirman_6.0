import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/l10n.dart';
import '../core/theme.dart';
import '../models/sensor_reading.dart';
import '../providers/app_state.dart';
import '../widgets/simple_chart.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AppState>().refreshHistory();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final t = context.tr;
    final data = state.history;

    final soil1 = data.map((e) => e.soil1).toList();
    final soil2 = data.map((e) => e.soil2).toList();
    final temp = data.map((e) => e.temperature).toList();
    final hum = data.map((e) => e.humidity).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(t.t('historyTitle')),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => state.refreshHistory(),
          ),
        ],
      ),
      body: data.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.show_chart, size: 40, color: Colors.grey),
                    const SizedBox(height: 12),
                    Text(
                      state.demoMode || state.deviceOnline
                          ? t.t('noReadings')
                          : t.t('backendUnavailable'),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: state.refreshHistory,
                      icon: const Icon(Icons.refresh),
                      label: Text(t.t('retry')),
                    ),
                  ],
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _chartCard(
                  context,
                  t.t('chartSoil1'),
                  soil1,
                  AppTheme.primary,
                  0,
                  100,
                ),
                const SizedBox(height: 12),
                _chartCard(
                  context,
                  t.t('chartSoil2'),
                  soil2,
                  AppTheme.accent,
                  0,
                  100,
                ),
                const SizedBox(height: 12),
                _chartCard(
                  context,
                  t.t('chartTemp'),
                  temp,
                  AppTheme.warning,
                  0,
                  50,
                ),
                const SizedBox(height: 12),
                _chartCard(
                  context,
                  t.t('chartHum'),
                  hum,
                  AppTheme.info,
                  0,
                  100,
                ),
                const SizedBox(height: 16),
                _summaryCard(context, data),
                const SizedBox(height: 16),
                _latestTable(context, data),
              ],
            ),
    );
  }

  Widget _chartCard(
    BuildContext context,
    String title,
    List<double> values,
    Color color,
    double mn,
    double mx,
  ) {
    final t = context.tr;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 140,
              child: SimpleLineChart(
                values: values,
                color: color,
                minY: mn,
                maxY: mx,
              ),
            ),
            const SizedBox(height: 4),
            if (values.isNotEmpty)
              Text(
                '${t.t('latest')}: ${values.last.toStringAsFixed(1)}  |  ${t.t('min')}: ${values.reduce((a, b) => a < b ? a : b).toStringAsFixed(1)}  |  ${t.t('max')}: ${values.reduce((a, b) => a > b ? a : b).toStringAsFixed(1)}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
          ],
        ),
      ),
    );
  }

  Widget _summaryCard(BuildContext context, List<SensorReading> data) {
    final t = context.tr;
    final avgSoil =
        data.map((e) => e.avgSoil).reduce((a, b) => a + b) / data.length;
    final avgTemp =
        data.map((e) => e.temperature).reduce((a, b) => a + b) / data.length;
    final avgHum =
        data.map((e) => e.humidity).reduce((a, b) => a + b) / data.length;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${t.t('summary')} (${data.length} ${t.t('readingsCount')})',
              style: Theme.of(context).textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _stat(
                  t.t('avgSoil'),
                  '${avgSoil.toStringAsFixed(1)}%',
                  AppTheme.primary,
                ),
                _stat(
                  t.t('avgTemp'),
                  '${avgTemp.toStringAsFixed(1)}°C',
                  AppTheme.warning,
                ),
                _stat(
                  t.t('avgHumidity'),
                  '${avgHum.toStringAsFixed(1)}%',
                  AppTheme.info,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _stat(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: color,
            fontSize: 18,
          ),
        ),
        Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
      ],
    );
  }

  Widget _latestTable(BuildContext context, List<SensorReading> data) {
    final t = context.tr;
    final recent = data.reversed.take(10).toList();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              t.t('recentReadings'),
              style: Theme.of(context).textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            ...recent.map(
              (r) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Text(
                      r.timeLabel,
                      style: const TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'S1 ${r.soil1}  S2 ${r.soil2}  T ${r.temperature}  H ${r.humidity}',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                    Icon(
                      r.pumpOn ? Icons.power : Icons.power_off,
                      size: 14,
                      color: r.pumpOn ? AppTheme.primary : Colors.grey,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
