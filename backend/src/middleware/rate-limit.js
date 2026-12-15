const FINESTRA_MAX_MS = 60 * 60 * 1000;

export function creaLimiteRichieste({ maxRichieste, finestraMs, prefisso }) {
  const richiestePerClient = new Map();
  let richiesteDaPulire = 0;

  return (req, res, next) => {
    const adesso = Date.now();
    const chiave = `${prefisso}:${req.ip}`;
    let limite = richiestePerClient.get(chiave);

    if (!limite || adesso - limite.inizio >= finestraMs) {
      limite = { inizio: adesso, conteggio: 0 };
      richiestePerClient.set(chiave, limite);
    }
    limite.conteggio += 1;
    richiesteDaPulire += 1;

    if (richiesteDaPulire >= 1000 || richiestePerClient.size > 10_000) {
      for (const [client, dati] of richiestePerClient) {
        if (adesso - dati.inizio >= Math.min(finestraMs, FINESTRA_MAX_MS)) {
          richiestePerClient.delete(client);
        }
      }
      richiesteDaPulire = 0;
    }

    if (limite.conteggio > maxRichieste) {
      const secondiRimanenti = Math.max(
        1,
        Math.ceil((finestraMs - (adesso - limite.inizio)) / 1000),
      );
      res.setHeader("Retry-After", secondiRimanenti);
      return res.status(429).json({ error: "Troppe richieste, riprova più tardi." });
    }
    return next();
  };
}
