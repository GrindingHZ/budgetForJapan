import { App, Tags } from 'aws-cdk-lib';
import { ApiStack } from './api-stack';
import { loadConfig, BoLuiConfig } from './config';
import { DataStack } from './data-stack';
import { JobsStack } from './jobs-stack';
import { NetworkStack } from './network-stack';
import { ReleasesStack } from './releases-stack';

export interface BoLuiStacks {
  config: BoLuiConfig;
  network: NetworkStack;
  data: DataStack;
  api: ApiStack;
  jobs: JobsStack;
  releases: ReleasesStack;
}

/** Builds the five stacks of spec 15.5 (network, data, api, jobs, releases) for one environment. */
export function buildApp(app: App): BoLuiStacks {
  const config = loadConfig(app);
  const env = { account: config.account, region: config.region };
  const p = config.prefix;

  // Pre-seed the AZ context so synth never calls AWS (the VPC checks its explicit AZs
  // against the stack's AZ list, which would otherwise be a lookup).
  const azKey = `availability-zones:account=${config.account}:region=${config.region}`;
  if (app.node.tryGetContext(azKey) === undefined) {
    app.node.setContext(azKey, config.availabilityZones);
  }

  Tags.of(app).add('app', 'bolui');
  Tags.of(app).add('env', config.envName);

  const network = new NetworkStack(app, `${p}-network`, { env, config });
  const data = new DataStack(app, `${p}-data`, {
    env,
    config,
    vpc: network.vpc,
    dbSecurityGroup: network.dbSecurityGroup,
    alarmTopic: network.alarmTopic,
  });
  const api = new ApiStack(app, `${p}-api`, {
    env,
    config,
    vpc: network.vpc,
    dbSecurityGroup: network.dbSecurityGroup,
    mediaBucket: data.mediaBucket,
    databaseUrlSecret: data.databaseUrlSecret,
    appSecret: data.appSecret,
    alarmTopic: network.alarmTopic,
  });
  const jobs = new JobsStack(app, `${p}-jobs`, {
    env,
    config,
    vpc: network.vpc,
    appSecurityGroup: network.appSecurityGroup,
    cluster: api.cluster,
    repository: api.repository,
    service: api.service,
    mediaBucket: data.mediaBucket,
    databaseUrlSecret: data.databaseUrlSecret,
    appSecret: data.appSecret,
    alarmTopic: network.alarmTopic,
    githubOidcProviderArn: network.githubOidcProviderArn,
  });
  const releases = new ReleasesStack(app, `${p}-releases`, {
    env,
    config,
    githubOidcProviderArn: network.githubOidcProviderArn,
  });

  return { config, network, data, api, jobs, releases };
}
