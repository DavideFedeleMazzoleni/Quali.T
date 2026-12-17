// US-01 / RF2 / UC-03: emissione JWT di sessione con claim tv (spec §2.3).
// Helper unico per login e cambio password dei tre ruoli: scadenza 1 h HS256.
// JWT_SECRET assente => eccezione (il chiamante la traduce in 500, mai bypass).
import jwt from "jsonwebtoken";

export function firmaTokenSessione({ id, ruolo, tokenVersion }) {
  const secret = process.env.JWT_SECRET;
  if (!secret) {
    throw new Error("La variabile JWT_SECRET non è configurata.");
  }
  return jwt.sign({ role: ruolo, tv: tokenVersion ?? 0 }, secret, {
    subject: String(id),
    expiresIn: "1h",
    algorithm: "HS256",
  });
}

// Shape SessioneResponse del contratto: { token, ruolo, email }.
export function creaSessione({ id, ruolo, email, tokenVersion }) {
  return {
    token: firmaTokenSessione({ id, ruolo, tokenVersion }),
    ruolo,
    email,
  };
}
