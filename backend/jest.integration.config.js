export default {
  testEnvironment: "node",
  testMatch: ["<rootDir>/test/integration/**/*.test.js"],
  transform: {},
  globalSetup: "<rootDir>/test/integration/global-setup.js",
  setupFiles: ["<rootDir>/test/integration/load-env.js"],
};
