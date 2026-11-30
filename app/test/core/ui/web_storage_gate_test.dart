import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supermarket_app/core/db/database_provider.dart';
import 'package:supermarket_app/core/db/storage_safety.dart';
import 'package:supermarket_app/core/ui/web_storage_gate.dart';

const _memory =
    'Votre navigateur ne garde pas les données : vos listes seront perdues à la fermeture de cet onglet.';
const _otherTab =
    "L'application est déjà ouverte dans un autre onglet. Fermez-le, puis rechargez cette page.";

Future<void> pumpGate(WidgetTester tester, StorageSafety safety) =>
    tester.pumpWidget(ProviderScope(
      overrides: [webStorageProvider.overrideWith((ref) => safety)],
      child: const MaterialApp(
        locale: Locale('fr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: WebStorageGate(child: Scaffold(body: Text('the app'))),
      ),
    ));

void main() {
  testWidgets('safe storage shows only the app', (tester) async {
    await pumpGate(tester, StorageSafety.safe);
    expect(find.text('the app'), findsOneWidget);
    expect(find.text(_memory), findsNothing);
    expect(find.text(_otherTab), findsNothing);
  });

  testWidgets('memory storage keeps the app and says lists will be lost',
      (tester) async {
    await pumpGate(tester, StorageSafety.memoryOnly);
    expect(find.text('the app'), findsOneWidget);
    expect(find.text(_memory), findsOneWidget);
  });

  testWidgets('a second tab on unsafe storage gets the message, not the app',
      (tester) async {
    await pumpGate(tester, StorageSafety.blockedOtherTab);
    expect(find.text(_otherTab), findsOneWidget);
    expect(find.text('the app'), findsNothing);
  });
}
