// US-02 / T-05: genera hash scrypt (lib/password.js) da incollare in seed.sql.
// Uso: node scripts/genera-hash.mjs "Password123!" ["altra-password"]
// Solo sviluppo: non fa parte del runtime dell'app.
import { hashPassword } from "../src/lib/password.js";

const password = process.argv.slice(2);
if (password.length === 0) {
  console.error('Uso: node scripts/genera-hash.mjs "Password123!"');
  process.exit(1);
}
for (const pw of password) {
  console.log(await hashPassword(pw));
}
