// Conventional Commits with the area scopes of TR-VC-05.
// Scope is optional (e.g. "ci: cache gradle"), but when given it must be one of these.
// Extra scopes for bots: deps (Renovate), release (release-please).
/** @type {import('@commitlint/types').UserConfig} */
module.exports = {
  extends: ['@commitlint/config-conventional'],
  rules: {
    'type-enum': [
      2,
      'always',
      ['feat', 'fix', 'refactor', 'test', 'docs', 'chore', 'ci', 'build', 'perf', 'revert'],
    ],
    'scope-enum': [
      2,
      'always',
      [
        'mobile',
        'capture',
        'api',
        'sync',
        'ai',
        'social',
        'insights',
        'contract',
        'sim',
        'fake-bank',
        'seed',
        'infra',
        'docs',
        'deps',
        'release',
      ],
    ],
    'header-max-length': [2, 'always', 100],
    'subject-case': [0],
    'body-max-line-length': [1, 'always', 200],
  },
};
