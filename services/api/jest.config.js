/** Unit tests: services (mocked repositories) and every *.rules.ts. */
module.exports = {
  moduleFileExtensions: ['js', 'json', 'ts'],
  rootDir: 'src',
  testRegex: '.*\\.spec\\.ts$',
  transform: { '^.+\\.ts$': ['ts-jest', { tsconfig: '<rootDir>/../tsconfig.json' }] },
  testEnvironment: 'node',
  setupFiles: ['<rootDir>/../test/unit-setup.ts'],
  collectCoverageFrom: ['**/*.service.ts', '**/*.rules.ts'],
  coverageDirectory: '../coverage',
  coverageThreshold: { global: { lines: 80, statements: 80 } },
};
