import { loadConfig } from './config.js';
import { Outbox } from './outbox.js';
import { buildApp } from './server.js';

const config = loadConfig();
const { app } = buildApp({
  outbox: new Outbox({ leaseMs: config.leaseMs }),
  scenariosDir: config.scenariosDir,
  maxWaitS: config.maxWaitS,
  logger: { level: config.logLevel },
});

const shutdown = (signal: string): void => {
  app.log.info({ signal }, 'shutting down');
  app.close().then(
    () => process.exit(0),
    () => process.exit(1),
  );
};
process.on('SIGTERM', () => shutdown('SIGTERM'));
process.on('SIGINT', () => shutdown('SIGINT'));

app.listen({ port: config.port, host: config.host }).then(
  (address) => app.log.info({ address, scenariosDir: config.scenariosDir }, 'sim-worker listening'),
  (err: unknown) => {
    app.log.error(err);
    process.exit(1);
  },
);
