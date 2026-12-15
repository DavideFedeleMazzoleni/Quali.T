// US-02 / T-06: validazione e normalizzazione della registrazione (spec §6.1).
import {
  normalizzaEmail,
  validaRegistrazione,
} from "../../src/lib/validazione.js";

const valido = {
  nome: "Mario",
  cognome: "Rossi",
  email: "mario.rossi@email.it",
  password: "Segreta!Trento42",
};

describe("T-06 validazione registrazione", () => {
  test("13. caso valido: email normalizzata, nome/cognome trimmmed", () => {
    const esito = validaRegistrazione({
      ...valido,
      nome: "  Mario ",
      cognome: " Rossi  ",
      email: "  MARIO.ROSSI@EMAIL.IT  ",
    });
    expect(esito.errore).toBeUndefined();
    expect(esito.valori).toEqual(valido);
    expect(normalizzaEmail("  MARIO.ROSSI@EMAIL.IT ")).toBe("mario.rossi@email.it");
  });

  test("14. mancanza di ciascun campo -> CAMPO_OBBLIGATORIO del campo giusto", () => {
    for (const campo of ["nome", "cognome", "email", "password"]) {
      const payload = { ...valido };
      delete payload[campo];
      const esito = validaRegistrazione(payload);
      expect(esito.errore?.codice).toBe("CAMPO_OBBLIGATORIO");
      expect(esito.errore?.campo).toBe(campo);
      expect(esito.errore?.messaggio).toMatch(new RegExp(campo));
    }
  });

  test("15. nome non valido (spazi, cifre, @, 101 char) -> NOME_NON_VALIDO; O'Neil/Anna-Maria/Jose' validi", () => {
    for (const nome of ["   ", "Mario2", "mario@email.it", "a".repeat(101)]) {
      expect(validaRegistrazione({ ...valido, nome }).errore?.codice).toBe("NOME_NON_VALIDO");
    }
    for (const nome of ["O'Neil", "Anna-Maria", "José"]) {
      expect(validaRegistrazione({ ...valido, nome }).errore).toBeUndefined();
    }
  });

  test("16. email malformate (5 varianti) -> EMAIL_NON_VALIDA", () => {
    for (const email of ["mario", "mario@", "@email.it", "mario@@email.it", `${"a".repeat(247)}@email.it`]) {
      expect(validaRegistrazione({ ...valido, email }).errore?.codice).toBe("EMAIL_NON_VALIDA");
    }
  });

  test("17. conferma_password diversa -> nessun errore (ignorata)", () => {
    const esito = validaRegistrazione({ ...valido, conferma_password: "diversa!" });
    expect(esito.errore).toBeUndefined();
  });

  test("18. campo pw nel body -> ignorato, si usa solo password", () => {
    const payload = { ...valido, pw: "Segreta!Trento42" };
    delete payload.password;
    const esito = validaRegistrazione(payload);
    expect(esito.errore?.codice).toBe("CAMPO_OBBLIGATORIO");
    expect(esito.errore?.campo).toBe("password");
  });
});
