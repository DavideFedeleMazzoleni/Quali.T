const passwordBaseComuni = [
  "password", "password1", "password123", "passw0rd", "p@ssword", "qwerty",
  "qwertyuiop", "123456", "123456789", "12345678", "1234567890", "111111",
  "000000", "admin", "administrator", "welcome", "welcome1", "letmein",
  "iloveyou", "monkey", "dragon", "master", "login", "changeme", "secret",
  "sunshine", "princess", "football", "baseball", "shadow", "superman",
  "trustno1", "whatever", "freedom", "hello", "access", "hottie", "zaq1zaq1",
  "abc123", "654321", "pass123", "passw0rd", "qazwsx", "1q2w3e4r",
  "asdfghjkl", "zxcvbnm", "ciao", "benvenuto", "benvenuta", "password",
  "trentino", "trento", "negozio", "qualit", "maria", "andrea", "francesco",
  "giuseppe", "giulia", "mario", "davide", "alessandro", "sole", "amore",
  "campagna", "famiglia", "computer", "internet", "espresso", "ciaociao",
  "pippo", "pluto", "paperino", "matteo", "lorenzo", "chiara", "francesca",
  "roberto", "stefano", "marco", "simone", "valentina", "elena", "giorgio",
];

const suffissiComuni = [
  "",
  ...Array.from({ length: 100 }, (_, index) => String(index)),
  "123", "1234", "12345", "123456", "!", "!!", "!1", "123!", "2024",
  "2025", "2026",
];

export const PASSWORD_COMUNI = new Set(
  passwordBaseComuni.flatMap((password) =>
    suffissiComuni.map((suffisso) => `${password}${suffisso}`.toLowerCase())
  ),
);

export function validaPassword(password, { email, nome, cognome } = {}) {
  if (typeof password !== "string" || password.length < 8 || password.length > 128) {
    return "PASSWORD_NON_VALIDA";
  }

  const normalizzata = password.normalize("NFKC").toLowerCase();
  if (PASSWORD_COMUNI.has(normalizzata)) {
    return "PASSWORD_COMUNE";
  }

  const datiProfilo = [email, nome, cognome]
    .filter((valore) => typeof valore === "string" && valore.trim())
    .map((valore) => valore.normalize("NFKC").trim().toLowerCase());
  if (datiProfilo.includes(normalizzata)) {
    return "PASSWORD_NON_VALIDA";
  }

  return null;
}
