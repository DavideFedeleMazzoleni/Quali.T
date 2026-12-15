// US-02 / T-18: schermata registrazione con password (AC-US02-01, 02, 04).
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:qualit_mobile/src/api/api_client.dart';
import 'package:qualit_mobile/src/features/registrazione/registrazione_page.dart';
import 'package:qualit_mobile/src/l10n/app_localizations.dart';
import 'package:qualit_mobile/src/models/registrazione.dart';
import 'package:qualit_mobile/src/theme/theme.dart';

class FakeApiClient extends ApiClient {
  FakeApiClient()
      : super(
          baseUrl: 'http://test',
          client: MockClient((_) async => http.Response('{}', 200)),
        );

  int chiamateRegistra = 0;
  Object? erroreDaLanciare;
  Completer<void>? cancello;

  @override
  Future<RegistrazioneResponse> registra(RegistrazioneRequest richiesta) async {
    chiamateRegistra++;
    if (cancello != null) await cancello!.future;
    if (erroreDaLanciare != null) throw erroreDaLanciare!;
    return RegistrazioneResponse(
      idUtente: 42,
      nome: richiesta.nome,
      cognome: richiesta.cognome,
      email: richiesta.email.toLowerCase(),
      stato: 'in_attesa',
    );
  }
}

Future<FakeApiClient> pompaPagina(WidgetTester tester) async {
  final fake = FakeApiClient();
  await tester.pumpWidget(
    MaterialApp(
      theme: creaTema(),
      locale: const Locale('it'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: RegistrazionePage(apiClient: fake),
    ),
  );
  await tester.pump();
  return fake;
}

Future<void> compilaValido(WidgetTester tester) async {
  final campi = find.byType(TextFormField);
  expect(campi, findsNWidgets(5));
  await tester.enterText(campi.at(0), 'Mario');
  await tester.enterText(campi.at(1), 'Rossi');
  await tester.enterText(campi.at(2), 'Mario.Rossi@Email.IT');
  await tester.enterText(campi.at(3), 'Segreta!Trento42');
  await tester.enterText(campi.at(4), 'Segreta!Trento42');
}

void main() {
  testWidgets('1. campi vuoti -> errori locali, nessuna chiamata HTTP',
      (tester) async {
    final fake = await pompaPagina(tester);
    await tester.tap(find.text('Registrati'));
    await tester.pump();
    expect(find.text('Campo obbligatorio'), findsNWidgets(4));
    expect(fake.chiamateRegistra, 0);
  });

  testWidgets('2. email "mario" -> errore email, nessuna chiamata',
      (tester) async {
    final fake = await pompaPagina(tester);
    await compilaValido(tester);
    await tester.enterText(find.byType(TextFormField).at(2), 'mario');
    await tester.tap(find.text('Registrati'));
    await tester.pump();
    expect(find.text('Inserisci un indirizzo email valido'), findsOneWidget);
    expect(fake.chiamateRegistra, 0);
  });

  testWidgets('3. password 7 caratteri -> errore policy, nessuna chiamata',
      (tester) async {
    final fake = await pompaPagina(tester);
    await compilaValido(tester);
    await tester.enterText(find.byType(TextFormField).at(3), 'corta12');
    await tester.enterText(find.byType(TextFormField).at(4), 'corta12');
    await tester.tap(find.text('Registrati'));
    await tester.pump();
    expect(find.textContaining('da 8 a 128 caratteri'), findsOneWidget);
    expect(fake.chiamateRegistra, 0);
  });

  testWidgets('4. conferma diversa -> errore conferma, nessuna chiamata',
      (tester) async {
    final fake = await pompaPagina(tester);
    await compilaValido(tester);
    await tester.enterText(find.byType(TextFormField).at(4), 'diversa!42');
    await tester.tap(find.text('Registrati'));
    await tester.pump();
    expect(find.text('Le password non coincidono'), findsOneWidget);
    expect(fake.chiamateRegistra, 0);
  });

  testWidgets('5. payload valido -> una POST e schermata di conferma',
      (tester) async {
    final fake = await pompaPagina(tester);
    await compilaValido(tester);
    await tester.tap(find.text('Registrati'));
    await tester.pumpAndSettle();
    expect(fake.chiamateRegistra, 1);
    expect(find.text('Controlla la tua email'), findsOneWidget);
    expect(find.textContaining('mario.rossi@email.it'), findsWidgets);
  });

  testWidgets('6. 409 -> banner email gia registrata, form conservato',
      (tester) async {
    final fake = await pompaPagina(tester);
    fake.erroreDaLanciare = const ApiException('EMAIL_GIA_REGISTRATA', 409);
    await compilaValido(tester);
    await tester.tap(find.text('Registrati'));
    await tester.pumpAndSettle();
    expect(find.text('Questa email è già registrata'), findsOneWidget);
    expect(find.text('Registrati'), findsOneWidget);
  });

  testWidgets('7. 400 PASSWORD_COMUNE -> messaggio localizzato, nessun crash',
      (tester) async {
    final fake = await pompaPagina(tester);
    fake.erroreDaLanciare = const ApiException('PASSWORD_COMUNE', 400);
    await compilaValido(tester);
    await tester.tap(find.text('Registrati'));
    await tester.pumpAndSettle();
    expect(find.textContaining('troppo comune'), findsOneWidget);
  });

  testWidgets('8. doppio tap -> una sola richiesta', (tester) async {
    final fake = await pompaPagina(tester);
    fake.cancello = Completer<void>();
    await compilaValido(tester);
    await tester.tap(find.text('Registrati'));
    await tester.pump();
    // In caricamento il bottone mostra lo spinner: il secondo tap lo colpisce.
    await tester.tap(find.byType(FilledButton), warnIfMissed: false);
    await tester.pump();
    expect(fake.chiamateRegistra, 1);
    fake.cancello!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Controlla la tua email'), findsOneWidget);
  });

  testWidgets('9. password mai presente nell albero widget dopo il successo',
      (tester) async {
    final fake = await pompaPagina(tester);
    await compilaValido(tester);
    await tester.tap(find.text('Registrati'));
    await tester.pumpAndSettle();
    // Dopo il successo il form (con i controller password) e' smontato:
    // nessun campo di testo e nessun Text contiene il segreto.
    expect(find.byType(TextFormField), findsNothing);
    final testi = tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data ?? '')
        .join(' ');
    expect(testi, isNot(contains('Segreta!Trento42')));
    expect(fake.chiamateRegistra, 1);
  });
}
