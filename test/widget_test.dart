import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:agrisense_app/core/l10n.dart';

void main() {
  test('offline states are translated in Hindi and Odia', () {
    for (final locale in [const Locale('hi'), const Locale('or')]) {
      final localizations = AppLocalizations(locale);
      expect(localizations.t('connected'), isNot('Connected'));
      expect(localizations.t('offline'), isNot('Offline'));
      expect(
        localizations.t('usingCachedData'),
        isNot('Showing saved readings. Reconnecting automatically...'),
      );
    }
  });

  testWidgets('smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: Text('AgriSense'))),
    );
    expect(find.text('AgriSense'), findsOneWidget);
  });
}
