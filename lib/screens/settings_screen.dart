import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/constants.dart';
import '../core/l10n.dart';
import '../providers/app_state.dart';
import '../providers/locale_provider.dart';
import '../providers/theme_provider.dart';
import '../services/storage_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late TextEditingController _urlCtrl;

  @override
  void initState() {
    super.initState();
    final storage = context.read<StorageService>();
    _urlCtrl = TextEditingController(text: storage.baseUrl);
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final storage = context.read<StorageService>();
    final theme = context.watch<ThemeProvider>();
    final localeProvider = context.watch<LocaleProvider>();
    final t = context.tr;

    return Scaffold(
      appBar: AppBar(title: Text(t.t('settingsTitle'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.t('language'),
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  DropdownButton<String>(
                    value: localeProvider.locale.languageCode,
                    isExpanded: true,
                    items: [
                      DropdownMenuItem(
                        value: 'en',
                        child: Text(t.t('english')),
                      ),
                      DropdownMenuItem(value: 'hi', child: Text(t.t('hindi'))),
                      DropdownMenuItem(value: 'or', child: Text(t.t('odia'))),
                    ],
                    onChanged: (v) {
                      if (v != null) localeProvider.setLocale(v);
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.t('backendConnection'),
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _urlCtrl,
                    decoration: InputDecoration(
                      labelText: t.t('flaskBaseUrl'),
                      hintText: t.t('flaskHint'),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      ElevatedButton(
                        onPressed: () {
                          state.setBaseUrl(_urlCtrl.text.trim());
                          ScaffoldMessenger.of(
                            context,
                          ).showSnackBar(SnackBar(content: Text(t.t('saved'))));
                        },
                        child: Text(t.t('save')),
                      ),
                      const SizedBox(width: 10),
                      OutlinedButton(
                        onPressed: () => state.refreshNow(),
                        child: Text(t.t('test')),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: SwitchListTile(
              title: Text(t.t('demoMode')),
              subtitle: Text(t.t('demoModeDesc')),
              value: state.demoMode,
              onChanged: (v) => state.setDemoMode(v),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.t('pollInterval'),
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  DropdownButton<int>(
                    value: state.pollInterval,
                    items: [3, 5, 10, 15, 30]
                        .map(
                          (s) => DropdownMenuItem(
                            value: s,
                            child: Text('$s ${t.t('seconds')}'),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) state.setPollInterval(v);
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.t('theme'),
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<String>(
                    segments: [
                      ButtonSegment(
                        value: 'system',
                        label: Text(t.t('system')),
                      ),
                      ButtonSegment(value: 'light', label: Text(t.t('light'))),
                      ButtonSegment(value: 'dark', label: Text(t.t('dark'))),
                    ],
                    selected: {storage.themeMode},
                    onSelectionChanged: (s) => theme.setThemeMode(s.first),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.t('about'),
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  const Text('AgriSense v2.0.0'),
                  Text(
                    t.t('aboutDesc'),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: () => launchUrl(Uri.parse('https://github.com')),
                    icon: const Icon(Icons.open_in_new),
                    label: Text(t.t('learnMore')),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.t('thresholds'),
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${t.t('drySoilAlert')}: < ${AppConstants.drySoilThreshold.toInt()}%',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
