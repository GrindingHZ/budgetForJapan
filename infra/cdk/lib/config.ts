import { App } from 'aws-cdk-lib';

/** Deployment environments. AWS dev serves the app's staging flavor, AWS prod the prod flavor (spec 12.8). */
export type EnvName = 'dev' | 'prod';

export interface BoLuiConfig {
  /** dev | prod (-c env=dev). */
  readonly envName: EnvName;
  /** Value of APP_ENV checked against the app's X-App-Env header (TR-NET-08). */
  readonly appEnvName: string;
  readonly account: string;
  /** ap-southeast-5 (Malaysia), spec 15.5. */
  readonly region: string;
  /** Given explicitly so synth never does an AZ lookup (works offline). */
  readonly availabilityZones: string[];
  readonly domain: string;
  /** api.<domain> for prod, api-dev.<domain> for dev (TR-NET-07). */
  readonly apiHostname: string;
  /** ACM certificate for apiHostname (same region as the ALB). */
  readonly certificateArn: string;
  /** Optional Route 53 hosted zone; when set an alias record is created. */
  readonly hostedZoneId?: string;
  readonly hostedZoneName?: string;
  readonly apiDesiredCount: number;
  readonly minAppVersion: string;
  readonly clerkAuthorizedParties: string;
  /** GitHub owner/repo trusted by the OIDC deploy roles. */
  readonly githubRepo: string;
  /** Existing GitHub OIDC provider ARN; when unset the api stack creates one. */
  readonly githubOidcProviderArn?: string;
  readonly alarmEmail?: string;
  /** Stack/resource name prefix, e.g. bolui-dev. */
  readonly prefix: string;
}

type Ctx = Record<string, unknown>;

function str(v: unknown): string | undefined {
  return typeof v === 'string' && v.length > 0 ? v : undefined;
}

/**
 * Reads configuration from CDK context only (no AWS calls, no lookups).
 * Top-level context (-c key=value) overrides the per-environment block in cdk.json.
 */
export function loadConfig(app: App): BoLuiConfig {
  const envName = app.node.tryGetContext('env') as string | undefined;
  if (envName !== 'dev' && envName !== 'prod') {
    throw new Error(`Pass -c env=dev or -c env=prod (got ${String(envName)})`);
  }
  const block = (app.node.tryGetContext(envName) ?? {}) as Ctx;
  const get = (key: string): unknown => app.node.tryGetContext(key) ?? block[key];

  const account = str(get('account')) ?? (envName === 'dev' ? '111111111111' : '222222222222');
  const region = str(get('region')) ?? 'ap-southeast-5';
  const azRaw = get('availabilityZones');
  const availabilityZones = Array.isArray(azRaw)
    ? (azRaw as string[])
    : typeof azRaw === 'string'
      ? azRaw.split(',')
      : [`${region}a`, `${region}b`];
  const domain = str(get('domain')) ?? 'bolui.example';
  const apiHostname = envName === 'prod' ? `api.${domain}` : `api-dev.${domain}`;
  const certificateArn =
    str(get('certificateArn')) ??
    `arn:aws:acm:${region}:${account}:certificate/00000000-0000-0000-0000-000000000000`;
  const desired = Number(get('apiDesiredCount') ?? 2);

  return {
    envName,
    appEnvName: str(get('appEnvName')) ?? (envName === 'prod' ? 'prod' : 'staging'),
    account,
    region,
    availabilityZones,
    domain,
    apiHostname,
    certificateArn,
    hostedZoneId: str(get('hostedZoneId')),
    hostedZoneName: str(get('hostedZoneName')) ?? domain,
    apiDesiredCount: Number.isFinite(desired) ? desired : 2,
    minAppVersion: String(get('minAppVersion') ?? '1'),
    clerkAuthorizedParties: str(get('clerkAuthorizedParties')) ?? '',
    githubRepo: str(get('githubRepo')) ?? 'bolui-app/bolui',
    githubOidcProviderArn: str(get('githubOidcProviderArn')),
    alarmEmail: str(get('alarmEmail')),
    prefix: `bolui-${envName}`,
  };
}

/** SSM parameter names read by .github/workflows/deploy.yml and release-mobile.yml. */
export const ssmNames = (env: EnvName) => ({
  clusterName: `/bolui/${env}/api/cluster-name`,
  serviceName: `/bolui/${env}/api/service-name`,
  ecrRepoUri: `/bolui/${env}/api/ecr-repo-uri`,
  privateSubnetIds: `/bolui/${env}/network/private-subnet-ids`,
  jobsTaskFamily: `/bolui/${env}/jobs/task-definition-family`,
  jobsContainerName: `/bolui/${env}/jobs/container-name`,
  jobsSecurityGroupId: `/bolui/${env}/jobs/security-group-id`,
  releasesBucketName: `/bolui/${env}/releases/bucket-name`,
  releasesBaseUrl: `/bolui/${env}/releases/base-url`,
});
