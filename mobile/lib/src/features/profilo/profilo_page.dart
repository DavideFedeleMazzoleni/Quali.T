// US-01 / T-11: schermata profilo cittadino (MU-Fig.4, spec §8.1).
// Nome, cognome, telefono, indirizzo, foto (solo riferimento, con alt
// testuale), tre toggle notifiche; email in sola lettura (SP03 lato UI:
// non viene mai inviata nella PATCH). Cambio password in una pagina
// dedicata (T-10) con sostituzione immediata del token salvato (S13).
import 'package:flutter/material.dart';
import 'package:qualit_mobile/src/api/api_client.dart';
import 'package:qualit_mobile/src/features/accesso/cambio_password_page.dart';
import 'package:qualit_mobile/src/features/messaggi_errore.dart';
import 'package:qualit_mobile/src/features/profilo/profilo_controller.dart';
import 'package:qualit_mobile/src/l10n/app_localizations.dart';
import 'package:qualit_mobile/src/models/accesso.dart';
import 'package:qualit_mobile/src/theme/tokens.dart';

class ProfiloPage extends StatefulWidget {
  const ProfiloPage({
    super.key,
    required this.apiClient,
    required this.token,
    this.controller,
    this.onEsci,
    this.onNuovaSessione,
  });

  final ApiClient apiClient;

  /// Token di sessione cittadino corrente.
  final String token;
  final ProfiloController? controller;
  final VoidCallback? onEsci;
  final ValueChanged<Sessione>? onNuovaSessione;

  @override
  State<ProfiloPage> createState() => _ProfiloPageState();
}

class _ProfiloPageState extends State<ProfiloPage> {
  late final ProfiloController _controller =
      widget.controller ??
      ProfiloController(widget.apiClient, token: widget.token);
  final TextEditingController _nome = TextEditingController();
  final TextEditingController _cognome = TextEditingController();
  final TextEditingController _telefono = TextEditingController();
  final TextEditingController _indirizzo = TextEditingController();
  final TextEditingController _foto = TextEditingController();
  bool _notificheOfferte = true;
  bool _notificheEmail = true;
  bool _notificheSms = false;
  bool _campiInizializzati = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_aggiorna);
    WidgetsBinding.instance.addPostFrameCallback((_) => _controller.carica());
  }

  void _aggiorna() {
    if (!mounted) return;
    if (!_campiInizializzati && _controller.profilo != null) {
      final profilo = _controller.profilo!;
      _nome.text = profilo.nome;
      _cognome.text = profilo.cognome;
      _telefono.text = profilo.telefono ?? '';
      _indirizzo.text = profilo.indirizzo ?? '';
      _foto.text = profilo.foto ?? '';
      _notificheOfferte = profilo.notificheOfferte;
      _notificheEmail = profilo.notificheEmail;
      _notificheSms = profilo.notificheSms;
      _campiInizializzati = true;
    }
    setState(() {});
  }

  @override
  void dispose() {
    _controller.removeListener(_aggiorna);
    if (widget.controller == null) _controller.dispose();
    _nome.dispose();
    _cognome.dispose();
    _telefono.dispose();
    _indirizzo.dispose();
    _foto.dispose();
    super.dispose();
  }

  Widget _campoErrore(String campo, AppLocalizations l10n) {
    final String? codice = _controller.erroriCampi[campo];
    if (codice == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(
        top: DesignToken.spazioXs,
        left: DesignToken.spazioS,
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          messaggioPerCodiceErrore(l10n, codice),
          style: const TextStyle(color: DesignToken.erroreTesto),
        ),
      ),
    );
  }

  Widget _anteprimaFoto(AppLocalizations l10n) {
    final String riferimento = _foto.text.trim();
    final bool remota =
        riferimento.startsWith('http://') || riferimento.startsWith('https://');
    final Widget anteprima;
    if (remota) {
      anteprima = Image.network(
        riferimento,
        semanticLabel: l10n.fotoAlt,
        height: 96,
        errorBuilder: (_, _, _) => const Icon(
          Icons.person_outline,
          size: 48,
          color: DesignToken.verde,
        ),
      );
    } else {
      // Percorso relativo o nessun riferimento: icona con alt testuale.
      anteprima = const Icon(
        Icons.person_outline,
        size: 48,
        color: DesignToken.verde,
      );
    }
    return Semantics(label: l10n.fotoAlt, container: true, child: anteprima);
  }

  Future<void> _vaiACambioPassword() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CambioPasswordPage(
          apiClient: widget.apiClient,
          token: _controller.tokenCorrente,
          onNuovaSessione: (nuova) {
            // Sostituzione immediata del token salvato (S13, via profilo).
            _controller.sostituisciToken(nuova.token);
            widget.onNuovaSessione?.call(nuova);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(DesignToken.spazioL),
          children: [
            const SizedBox(height: DesignToken.spazioS),
            Text(
              l10n.ilTuoAccount,
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: DesignToken.spazioXl),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(DesignToken.spazioL),
                child: switch (_controller.stato) {
                  StatoProfilo.caricamento => Semantics(
                    liveRegion: true,
                    container: true,
                    child: Column(
                      children: [
                        const CircularProgressIndicator(
                          color: DesignToken.verdeScuro,
                        ),
                        const SizedBox(height: DesignToken.spazioM),
                        Text(l10n.caricamentoProfilo),
                      ],
                    ),
                  ),
                  StatoProfilo.errore => Semantics(
                    liveRegion: true,
                    container: true,
                    child: Text(
                      messaggioPerCodiceErrore(
                        l10n,
                        _controller.codiceErroreGenerale ?? 'ERRORE_INTERNO',
                      ),
                    ),
                  ),
                  StatoProfilo.pronto => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(child: _anteprimaFoto(l10n)),
                      const SizedBox(height: DesignToken.spazioM),
                      TextFormField(
                        controller: _nome,
                        decoration: InputDecoration(labelText: l10n.nome),
                        textInputAction: TextInputAction.next,
                      ),
                      _campoErrore('nome', l10n),
                      const SizedBox(height: DesignToken.spazioM),
                      TextFormField(
                        controller: _cognome,
                        decoration: InputDecoration(labelText: l10n.cognome),
                        textInputAction: TextInputAction.next,
                      ),
                      _campoErrore('cognome', l10n),
                      const SizedBox(height: DesignToken.spazioM),
                      // Email fissa: sola lettura, mai inviata nella PATCH.
                      TextFormField(
                        initialValue: _controller.profilo?.email ?? '',
                        enabled: false,
                        decoration: InputDecoration(labelText: l10n.email),
                      ),
                      const SizedBox(height: DesignToken.spazioM),
                      TextFormField(
                        controller: _telefono,
                        decoration: InputDecoration(labelText: l10n.telefono),
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.next,
                      ),
                      const SizedBox(height: DesignToken.spazioM),
                      TextFormField(
                        controller: _indirizzo,
                        decoration: InputDecoration(labelText: l10n.indirizzo),
                        textInputAction: TextInputAction.next,
                      ),
                      const SizedBox(height: DesignToken.spazioM),
                      TextFormField(
                        controller: _foto,
                        decoration: InputDecoration(
                          labelText: l10n.fotoRiferimento,
                        ),
                        autocorrect: false,
                        enableSuggestions: false,
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: DesignToken.spazioM),
                      SwitchListTile(
                        title: Text(l10n.notificheOfferte),
                        value: _notificheOfferte,
                        onChanged: (v) => setState(() => _notificheOfferte = v),
                      ),
                      SwitchListTile(
                        title: Text(l10n.notificheEmail),
                        value: _notificheEmail,
                        onChanged: (v) => setState(() => _notificheEmail = v),
                      ),
                      SwitchListTile(
                        title: Text(l10n.notificheSms),
                        value: _notificheSms,
                        onChanged: (v) => setState(() => _notificheSms = v),
                      ),
                      if (_controller.codiceErroreGenerale != null) ...[
                        const SizedBox(height: DesignToken.spazioS),
                        Semantics(
                          liveRegion: true,
                          container: true,
                          child: Text(
                            messaggioPerCodiceErrore(
                              l10n,
                              _controller.codiceErroreGenerale!,
                            ),
                            style: const TextStyle(
                              color: DesignToken.erroreTesto,
                            ),
                          ),
                        ),
                      ],
                      if (_controller.salvato) ...[
                        const SizedBox(height: DesignToken.spazioS),
                        Semantics(
                          liveRegion: true,
                          container: true,
                          child: Text(l10n.profiloSalvato),
                        ),
                      ],
                      const SizedBox(height: DesignToken.spazioL),
                      FilledButton(
                        onPressed: _controller.inSalvataggio
                            ? null
                            : () => _controller.salva(
                                nome: _nome.text,
                                cognome: _cognome.text,
                                telefono: _telefono.text,
                                indirizzo: _indirizzo.text,
                                foto: _foto.text,
                                notificheOfferte: _notificheOfferte,
                                notificheEmail: _notificheEmail,
                                notificheSms: _notificheSms,
                              ),
                        child: _controller.inSalvataggio
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                ),
                              )
                            : Text(l10n.salvaModifiche),
                      ),
                      const SizedBox(height: DesignToken.spazioM),
                      OutlinedButton(
                        onPressed: _vaiACambioPassword,
                        child: Text(l10n.cambiaPassword),
                      ),
                      const SizedBox(height: DesignToken.spazioS),
                      TextButton(
                        onPressed: widget.onEsci,
                        child: Text(l10n.esciDallAccount),
                      ),
                    ],
                  ),
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
