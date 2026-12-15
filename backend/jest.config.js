// US-02 / T-03: configurazione Jest (ESM nativo, nessun transform).
export default {
  testEnvironment: "node",
  globalSetup: "./test/setup.js",
  setupFilesAfterEnv: ["./test/setupAfterEnv.js"],
  testMatch: ["<rootDir>/test/**/*.test.js"],
};
