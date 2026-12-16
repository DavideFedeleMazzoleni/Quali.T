// US-02 / T-03: configurazione Jest (ESM nativo, nessun transform).
export default {
  testEnvironment: "node",
  globalSetup: "./test/setup.js",
  setupFilesAfterEnv: ["./test/setupAfterEnv.js"],
  testMatch: ["<rootDir>/test/**/*.test.js"],
  // La suite DB-backed di US-06 in test/integration/ resta separata
  // (npm run test:integration) e non fa parte della suite in CI.
  testPathIgnorePatterns: ["/test/integration/"],
};
