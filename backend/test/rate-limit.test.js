import assert from "node:assert/strict";
import { test } from "@jest/globals";
import { creaLimiteRichieste } from "../src/middleware/rate-limit.js";

test("request limiter rejects requests beyond the configured threshold", () => {
  const limita = creaLimiteRichieste({
    maxRichieste: 1,
    finestraMs: 60_000,
    prefisso: "test",
  });
  let nextCount = 0;
  const creaResponse = () => ({
    statusCode: 200,
    headers: {},
    body: null,
    setHeader(name, value) {
      this.headers[name] = value;
    },
    status(status) {
      this.statusCode = status;
      return this;
    },
    json(body) {
      this.body = body;
      return this;
    },
  });

  limita({ ip: "rate-limit-test" }, creaResponse(), () => { nextCount += 1; });
  const response = creaResponse();
  limita({ ip: "rate-limit-test" }, response, () => { nextCount += 1; });

  assert.equal(nextCount, 1);
  assert.equal(response.statusCode, 429);
  assert.equal(response.headers["Retry-After"] > 0, true);
  assert.deepEqual(response.body, {
    error: "Troppe richieste, riprova più tardi.",
  });
});
