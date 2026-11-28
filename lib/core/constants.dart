/// App-wide constants for AgriSense.
class AppConstants {
  AppConstants._();

  static const String appName = 'AgriSense';
  static const String appTagline = 'Smart Agriculture & Irrigation';

  /// Default backend base URL (Flask). Can be overridden in Settings.
  static const String defaultBaseUrl = 'http://192.168.1.100:5000';

  /// Polling interval for live data.
  static const Duration defaultPollInterval = Duration(seconds: 5);

  /// Thresholds (percent) for alerts.
  static const double drySoilThreshold = 30.0;
  static const double lowTankThreshold = 20.0;

  /// Storage keys
  static const String keyBaseUrl = 'base_url';
  static const String keyDemoMode = 'demo_mode';
  static const String keyPollInterval = 'poll_interval';
  static const String keyThemeMode = 'theme_mode';
  static const String keyLocale = 'locale';
  static const String keyAlerts = 'alerts';
  static const String keyCachedLatest = 'cached_latest';
  static const String keyCachedHistory = 'cached_history';
  static const String keyLastSyncedAt = 'last_synced_at';

  /// API endpoints
  static const String epLatest = '/api/latest';
  static const String epHistory = '/api/history';
  static const String epPump = '/api/pump';
  static const String epMode = '/api/mode';
  static const String epStatus = '/api/status';
  static const String epAlerts = '/api/alerts';
  static const String epThresholds = '/api/thresholds';
}
