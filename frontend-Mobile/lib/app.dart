import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'i18n/i18n.dart';
import 'screens/home_screen.dart';
import 'state/app_state.dart';
import 'theme.dart';

class QualiApp extends StatelessWidget {
  const QualiApp({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: state,
      child: Builder(
        builder: (context) {
          final app = AppScope.of(context);
          return MaterialApp(
            title: 'Quali.t',
            debugShowCheckedModeBanner: false,
            theme: buildTheme(),
            scaffoldMessengerKey: AppState.messengerKey,
            locale: Locale(app.locale),
            supportedLocales: const [Locale('it'), Locale('en'), Locale('de')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            builder: (context, child) {
              final content = child ?? const SizedBox.shrink();
              if (!app.offline) return content;
              // Banner "sei offline" (RF13) sopra a tutte le schermate.
              return Column(
                children: [
                  Material(
                    color: const Color(0xFF3A3A2A),
                    child: SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 8),
                        child: Semantics(
                          liveRegion: true,
                          child: Text(t('offline.banner'),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600)),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                      child: MediaQuery.removePadding(
                          context: context, removeTop: true, child: content)),
                ],
              );
            },
            home: const HomeScreen(),
          );
        },
      ),
    );
  }
}
