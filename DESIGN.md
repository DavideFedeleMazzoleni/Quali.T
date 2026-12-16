# DESIGN.md — Sistema di design Quali.T

Documento di riferimento del design system per il prototipo web (area business,
area operatore e landing). Fonte normativa dei valori: questo file e
`frontend/design/tokens.css`, che deve restare allineato ai token qui definiti.
Catalogo visivo dei componenti: `@frontend/design/library.html`.

---

## Overview

**Quali.T** mette in contatto produttori e commercianti locali di Trento con i
cittadini. L'interfaccia deve trasmettere tre qualità: **caldo**, **artigianale**,
**affidabile**.

- **Caldo:** fondo crema, superfici avorio, forme morbide e accenti terracotta.
  L'interfaccia ricorda una bottega di quartiere, non un portale corporate.
- **Artigianale:** titoli in Fraunces (serif variabile, con corsivo per le
  parole chiave), dettagli editoriali (eyebrow maiuscole, numeri grandi,
  etichette brevi).
- **Affidabile:** contrasto alto, gerarchia chiara, azioni esplicite e stati
  sempre leggibili. Le superfici chiare sono il default; non esiste tema scuro
  in questa fase.

Il pubblico è duplice: negozianti e produttori che gestiscono catalogo,
promozioni e ritiri (desktop/tablet, Chrome, Firefox, Safari, Edge), e
operatori del Comune che moderano segnalazioni. Entrambi devono completare le
operazioni frequenti in pochi passaggi, con testi in italiano.

Il linguaggio visivo riprende il prototipo esistente (verde oliva, crema,
arancio terracotta, Fraunces + Inter) correggendo i contrasti insufficienti.
Riferimenti esterni: la chiarezza editoriale dei mercati contadini europei per
la gerarchia tipografica; le interfacce di gestione artigianale per l'uso di
card e pannelli. Non si prendono da esses: ombre pesanti, angoli netti,
saturi accesi.

## Colors

La palette è costruita su **verde oliva** (identità e testo), **crema**
(fondo caldo), **avorio** (superfici) e **terracotta** (solo azioni primarie e
richiami). Gli stati di sistema usano verdi, ocra e rossi scuri verificati su
fondi tenui dedicati.

- **Primary (#41513B):** verde oliva profondo. Testo principale, barra di
  navigazione, titoli. Hover: `#33412E`.
- **Secondary (#61734F):** verde oliva medio. Elementi di supporto, grafici,
  bordi in hover. Bianco su secondary ha contrasto 5.16:1.
- **Accent (#9C4522):** terracotta bruciata. Unica azione primaria per
  schermata, link in linea, eyebrow. Hover: `#7F3518`.
- **Success (#2F6B3F):** stato positivo su fondo `success-soft (#E9EDDF)`.
- **Warning (#6B5A1E):** stato in attesa su fondo `warning-soft (#F3F0E5)`.
- **Danger (#9B2C2C):** azioni distruttive su fondo `danger-soft (#FBE6E3)`.
- **Neutral (crema/avorio):** `bg #F4EDE7` per la pagina, `surface #FFFAF2`
  per i campi, `surface-raised #FFFFFF` per pannelli e card.

**Colori decorativi vietati come testo:** `accent-decorative #D57853` e
`secondary-light #7D8F5F` hanno contrasto insufficiente su fondi chiari; sono
ammessi solo per barre, grafici e illustrazioni. Le vecchie variabili
`--muted #7A8468`, `--orange #D57853`, `--green-light` usate come sfondo della
navbar non sono più valide.

### Contrasti verificati (WCAG 2.1 AA, testo normale ≥ 4.5:1)

| Coppia | Rapporto |
| :--- | :--- |
| testo `#41513B` su fondo `#F4EDE7` | 7.35:1 |
| testo `#41513B` su superficie `#FFFAF2` | 8.20:1 |
| testo attenuato `#55604A` su fondo `#F4EDE7` | 5.74:1 |
| testo attenuato `#55604A` su superficie `#FFFAF2` | 6.40:1 |
| bianco su primary `#41513B` | 8.52:1 |
| bianco su secondary `#61734F` | 5.16:1 |
| bianco su accent `#9C4522` | 6.39:1 |
| accent `#9C4522` su accent-soft `#FDEEE2` | 5.63:1 |
| success `#2F6B3F` su success-soft `#E9EDDF` | 5.35:1 |
| warning `#6B5A1E` su warning-soft `#F3F0E5` | 5.93:1 |
| danger `#9B2C2C` su danger-soft `#FBE6E3` | 6.28:1 |
| bianco su danger `#9B2C2C` | 7.53:1 |

Il placeholder dei campi usa `text-muted` a piena opacità (mai grigio chiaro).
Il fuoco da tastiera (`:focus-visible`) usa terracotta `#9C4522` a 3px con
offset 2px, più alone `shadow-focus` sui campi: contrasto ≥ 3:1 su tutte le
superfici chiare.

```yaml
colors:
  bg: "#f4ede7"
  surface: "#fffaf2"
  surface-raised: "#ffffff"
  text: "#41513b"
  text-muted: "#55604a"
  primary: "#41513b"
  primary-hover: "#33412e"
  on-primary: "#ffffff"
  secondary: "#61734f"
  on-secondary: "#ffffff"
  secondary-light: "#7d8f5f"
  accent: "#9c4522"
  accent-hover: "#7f3518"
  on-accent: "#ffffff"
  accent-soft: "#fdeee2"
  accent-decorative: "#d57853"
  success: "#2f6b3f"
  on-success: "#ffffff"
  success-soft: "#e9eddf"
  warning: "#6b5a1e"
  on-warning: "#ffffff"
  warning-soft: "#f3f0e5"
  danger: "#9b2c2c"
  danger-hover: "#7f2222"
  on-danger: "#ffffff"
  danger-soft: "#fbe6e3"
  border: "rgba(65, 81, 59, 0.16)"
  border-strong: "rgba(65, 81, 59, 0.32)"
  focus: "#9c4522"
  overlay: "rgba(65, 81, 59, 0.45)"
```

## Typography

Due famiglie locali (nessun CDN esterno):

- **Fraunces** (variabile, 100–900): display, titoli di pagina, metriche, nomi
  nei pannelli. Usare il corsivo solo per enfasi nelle frasi (es. “vetrina”).
- **Inter** (variabile, 400–700): corpo, etichette, pulsanti, tabelle, dati.

Scala: display 56px, h1 40px, h2 24px, h3/eyebrow 12px maiuscolo con
letter-spacing 0.12em, body 16px, body-sm/label 14px, caption 12px, metric
36px. Interlinea: 1.1 per display, 1.25 per titoli, 1.6 per corpo. I titoli h1
in pagina scendono a 24px sotto 760px.

```yaml
typography:
  display:
    fontFamily: Fraunces
    fontSize: 56px
    fontWeight: 500
    lineHeight: 1.1
    letterSpacing: -0.02em
  h1:
    fontFamily: Fraunces
    fontSize: 40px
    fontWeight: 500
    lineHeight: 1.1
    letterSpacing: -0.02em
  h2:
    fontFamily: Fraunces
    fontSize: 24px
    fontWeight: 600
    lineHeight: 1.25
  h3:
    fontFamily: Inter
    fontSize: 12px
    fontWeight: 700
    lineHeight: 1.6
    letterSpacing: 0.12em
  body:
    fontFamily: Inter
    fontSize: 16px
    fontWeight: 400
    lineHeight: 1.6
  body-sm:
    fontFamily: Inter
    fontSize: 14px
    fontWeight: 400
    lineHeight: 1.6
  caption:
    fontFamily: Inter
    fontSize: 12px
    fontWeight: 600
    lineHeight: 1.6
  label:
    fontFamily: Inter
    fontSize: 14px
    fontWeight: 600
    lineHeight: 1.6
  metric:
    fontFamily: Fraunces
    fontSize: 36px
    fontWeight: 500
    lineHeight: 1.1
```

## Layout

Impaginazione fluida con larghezza massima **1210px** (`.page-shell`) e margini
laterali di 48px su desktop, 16–32px su mobile. Form di accesso: card centrata
max 480px; registrazione negozio: colonna max 850px con griglia a 2 colonne che
diventa 1 colonna sotto 760px. La barra di navigazione è sticky, alta 72px,
verde primary con testo bianco.

Scala di spaziatura basata su 4/8: `4 · 8 · 16 · 24 · 32 · 48 · 64px`.
I pannelli usano padding 24px (16px su mobile). Le tabelle hanno larghezza
minima 720px e scroll orizzontale dentro `.table-wrap`. Breakpoint: 420px,
560px, 760px, 900px, 1024px. Target minimo delle azioni: 44px di altezza
(36px solo per le azioni compatte nelle tabelle).

```yaml
spacing:
  xs: 4px
  sm: 8px
  md: 16px
  lg: 24px
  xl: 32px
  two-xl: 48px
  three-xl: 64px
  container: 1210px
  auth: 850px
  auth-card: 480px
  reading: 480px
  header: 72px
  table-min: 720px
  min: 320px
  logo: 115px
  logo-sm: 105px
  home-logo: 125px
  menu-min: 150px
  card-min: 220px
  textarea-min: 120px
  control-height: 44px
  control-height-sm: 36px
  control-height-lg: 48px
  float-scroll: 65px
  float-thumb: 25px
  scroll-thumb: 34px
  discount-col: 135px
  status-min: 88px
```

## Elevation & Depth

La profondità è discreta: le superfici sono distinguibili soprattutto per
contrasto tonale (crema → avorio → bianco) e bordo sottile `border`. Le ombre
sono verdi oliva a bassa opacità:

- `shadow-sm 0 4px 14px rgba(65,81,59,0.06)` — card, navbar, pannelli.
- `shadow-md 0 12px 35px rgba(65,81,59,0.09)` — card in hover, menu lingua,
  card di accesso.
- `shadow-lg 0 22px 55px rgba(65,81,59,0.13)` — solo hero della landing.
- `shadow-focus 0 0 0 4px rgba(156,69,34,0.2)` — anello dei campi attivi.

I pannelli della dashboard non hanno ombra, solo bordo.

## Shapes

Forme morbide e organiche: angoli 8px (campi e pulsanti piccoli), 12px (card
dashboard e menu), 18px (pannelli e card), 28px (hero, card di accesso, card
grandi), pillola piena (pulsanti, badge di stato, trigger lingua). Le forme
organiche delle illustrazioni della landing restano un accento decorativo.

```yaml
rounded:
  sm: 8px
  md: 12px
  lg: 18px
  xl: 28px
  full: 9999px
```

## Motion & Micro-interaction

Movimento breve e sobrio, solo su hover/focus e apertura menu:

- `fast 150ms ease-out` — colore, bordo, trasformazione dei pulsanti.
- `base 250ms cubic-bezier(0.2,0.7,0.3,1)` — hover card, menu lingua, barre.
- `slow 350ms cubic-bezier(0.2,0.7,0.3,1)` — immagine hero.

I pulsanti si sollevano di 1px in hover e tornano in active; nessun movimento
in loop. Con `prefers-reduced-motion: reduce` le transizioni e le animazioni
scendono a 0.01ms e `scroll-behavior` torna `auto`.

```yaml
motion:
  fast:
    duration: 150ms
    delay: 0ms
    timingFunction: ease-out
  base:
    duration: 250ms
    delay: 0ms
    timingFunction: cubic-bezier(0.2, 0.7, 0.3, 1)
  slow:
    duration: 350ms
    delay: 0ms
    timingFunction: cubic-bezier(0.2, 0.7, 0.3, 1)
```

## Voice & Content Strategy

- **Tono:** diretto, concreto, cortese. Frasi brevi, verbi all'imperativo per
  le azioni (“Aggiungi al catalogo”, “Segna esaminata”), nessun gergo tecnico
  verso il negoziante.
- **Maiuscole:** sentence case per titoli, pulsanti, etichette e voci di menu;
  maiuscolo solo per eyebrow e intestazioni di tabella (via CSS).
- **Terminologia:** “vetrina” per la pagina pubblica del negozio, “catalogo”
  per l'elenco prodotti, “prenotazione” e “ritiro” per il flusso ordine,
  “segnalazione” per i report, “operatore” per l'account comunale. Non usare
  sinonimi inglesi (“dashboard” resta solo come titolo della schermata).
- **Etichette azioni:** verbo + oggetto; evitare “OK”, “Invia” da solo,
  “Clicca qui”. Le azioni distruttive dicono cosa succede (“Sospendi account”,
  “Rimuovi”).
- **Stati vuoti, caricamento, errore:** lo stato vuoto dice cosa manca e offre
  l'azione successiva; l'errore dice cosa non è valido e come correggerlo; il
  successo conferma l'esito in `role="status"`.
- **Numeri, date, unità:** valuta in euro con virgola e simbolo (`7,90 €`), date
  `GG/MM/AAAA` nei dati e `22 novembre 2026` nei testi lunghi, ore `HH:MM`.
  Fino a quattro cifre senza separatore, oltre con punto (`1.248`).

## Components

Il catalogo visivo con tutti gli stati è in `@frontend/design/library.html`.
Le classi condivise sono in `@frontend/design/library.css`; i mockup della
vertical slice in `@frontend/design/mockup.html`.

- **Pulsanti** → `@frontend/design/library.html#buttons`: `.main-button` /
  `button` primario terracotta, `.button-secondary` avorio con bordo,
  `.danger-button` rosso. Stati: default, hover, active, focus-visible,
  disabled, small (36px).
- **Campi form** → `@frontend/design/library.html#forms`: `.field` con label
  sempre visibile, input 48px, placeholder `text-muted`, errore bordo danger,
  disabled su fondo crema, focus terracotta con alone.
- **Stati e messaggi** → `@frontend/design/library.html#status`: `.status`
  (successo), `.status.warning`, `.status--danger`, `.feedback` con bordo
  sinistro.
- **Pannelli e card** → `@frontend/design/library.html#panels`: `.panel`,
  `.panel-grid`, `.data-grid`, `.data-card`, `.metric`, `.data-row`.
- **Tabelle** → `@frontend/design/library.html#tables`: `.table-wrap` +
  `.data-table`, scroll orizzontale su mobile.
- **Navigazione e accesso** → `@frontend/design/library.html#navigation`:
  `.qualit-navbar`, `.qualit-nav`, `.logout-button`, `.language-trigger`,
  `.auth-card`, `.wide-auth`, `.back-home`.
- **Segnalazioni** → `@frontend/design/library.html#reports`: `.report-card`,
  `.report-head`, azioni compatte.

```yaml
components:
  page-background:
    backgroundColor: "{colors.bg}"
    textColor: "{colors.text}"
  divider:
    backgroundColor: "{colors.border}"
    height: 1px
  panel-border:
    backgroundColor: "{colors.border}"
  page-muted-text:
    backgroundColor: "{colors.bg}"
    textColor: "{colors.text-muted}"
  button-primary:
    backgroundColor: "{colors.accent}"
    textColor: "{colors.on-accent}"
    rounded: "{rounded.full}"
    padding: 16px 32px
    height: 44px
  button-primary-hover:
    backgroundColor: "{colors.accent-hover}"
    textColor: "{colors.on-accent}"
  button-primary-disabled:
    backgroundColor: "{colors.accent-soft}"
    textColor: "{colors.accent}"
  button-secondary:
    backgroundColor: "{colors.surface-raised}"
    textColor: "{colors.primary}"
    rounded: "{rounded.full}"
    padding: 8px 24px
    height: 44px
  button-secondary-hover:
    backgroundColor: "{colors.success-soft}"
    textColor: "{colors.primary}"
  input-border:
    backgroundColor: "{colors.border-strong}"
  button-danger:
    backgroundColor: "{colors.danger}"
    textColor: "{colors.on-danger}"
    rounded: "{rounded.full}"
  button-danger-hover:
    backgroundColor: "{colors.danger-hover}"
    textColor: "{colors.on-danger}"
  nav-bar:
    backgroundColor: "{colors.primary}"
    textColor: "{colors.on-primary}"
  nav-link-hover:
    backgroundColor: "{colors.primary-hover}"
    textColor: "{colors.on-primary}"
  input-default:
    backgroundColor: "{colors.surface}"
    textColor: "{colors.text}"
    rounded: "{rounded.sm}"
    padding: 8px 16px
    height: 48px
  input-focus:
    backgroundColor: "{colors.surface-raised}"
    textColor: "{colors.text}"
  input-disabled:
    backgroundColor: "{colors.bg}"
    textColor: "{colors.text-muted}"
  role-note:
    backgroundColor: "{colors.accent-soft}"
    textColor: "{colors.accent}"
    rounded: "{rounded.sm}"
  status-success:
    backgroundColor: "{colors.success-soft}"
    textColor: "{colors.success}"
    rounded: "{rounded.full}"
    padding: 4px 8px
  status-warning:
    backgroundColor: "{colors.warning-soft}"
    textColor: "{colors.warning}"
    rounded: "{rounded.full}"
    padding: 4px 8px
  status-danger:
    backgroundColor: "{colors.danger-soft}"
    textColor: "{colors.danger}"
    rounded: "{rounded.full}"
    padding: 4px 8px
  chart-bar:
    backgroundColor: "{colors.secondary-light}"
    rounded: "{rounded.sm}"
  decorative-accent:
    backgroundColor: "{colors.accent-decorative}"
  overlay:
    backgroundColor: "{colors.overlay}"
  panel:
    backgroundColor: "{colors.surface-raised}"
    textColor: "{colors.text}"
    rounded: "{rounded.lg}"
    padding: 24px
  focus-ring:
    backgroundColor: "{colors.focus}"
    rounded: "{rounded.sm}"
```

## Do's and Don'ts

- **Do** usare un solo pulsante primario terracotta per schermata e lasciare
  secondarie le altre azioni.
- **Do** usare i token di `frontend/design/tokens.css`; nessun colore grezzo
  (esadecimale, `rgb`, `hsl`) né misura fissa ripetuta nei CSS di pagina e nei
  componenti Vue. Restano ammessi breakpoint delle media query, `clamp()`
  tipografici, percentuali, trasformazioni e valori dinamici da JavaScript.
- **Do** mantenere label visibili per ogni campo, alt descrittivo o `alt=""` per
  decorativi, e `:focus-visible` su ogni elemento interattivo.
- **Do** verificare 1280px e 390px senza overflow orizzontale.
- **Don't** usare `secondary-light` o `accent-decorative` come colore del testo.
- **Don't** introdurre nuove famiglie di font, nuove palette o tema scuro senza
  una decisione registrata in `AGENTS.md` §11.
- **Don't** modificare i mockup normativi MU-Fig.15–25: gli scostamenti vanno
  approvati in `frontend/design/MOCKUP-REVIEW.md` o registrati come `CH-*`.
- **Don't** nascondere il focus da tastiera o rimuovere `alt` per estetica.
