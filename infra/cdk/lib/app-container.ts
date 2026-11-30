import * as ecs from 'aws-cdk-lib/aws-ecs';
import * as iam from 'aws-cdk-lib/aws-iam';
import * as s3 from 'aws-cdk-lib/aws-s3';
import * as secretsmanager from 'aws-cdk-lib/aws-secretsmanager';
import { BoLuiConfig } from './config';
import { APP_SECRET_KEYS } from './data-stack';

export interface AppContainerInputs {
  readonly config: BoLuiConfig;
  readonly mediaBucket: s3.IBucket;
  readonly databaseUrlSecret: secretsmanager.ISecret;
  readonly appSecret: secretsmanager.ISecret;
}

/**
 * Environment for the API and job containers (spec 13.11). Same image, same config.
 * S3_ENDPOINT / S3_PUBLIC_ENDPOINT / S3_FORCE_PATH_STYLE are LocalStack-only and stay unset
 * on AWS, so the SDK uses the regional S3 host (TR-NET-04).
 */
export function appEnvironment(i: AppContainerInputs): Record<string, string> {
  return {
    NODE_ENV: 'production',
    PORT: '3000',
    AUTH_MODE: 'clerk',
    CLERK_AUTHORIZED_PARTIES: i.config.clerkAuthorizedParties,
    S3_BUCKET: i.mediaBucket.bucketName,
    AWS_REGION: i.config.region,
    APP_ENV: i.config.appEnvName,
    MIN_APP_VERSION: i.config.minAppVersion,
    AI_PROVIDER: 'anthropic',
    AI_GUESS_MODEL: 'claude-haiku-5-5',
    AI_INSIGHT_MODEL: 'claude-opus-5-5',
    LOG_LEVEL: 'info',
  };
}

/** Secrets Manager values injected as ECS task secrets (never plain env, never in the template). */
export function appSecrets(i: AppContainerInputs): Record<string, ecs.Secret> {
  const secrets: Record<string, ecs.Secret> = {
    DATABASE_URL: ecs.Secret.fromSecretsManager(i.databaseUrlSecret),
  };
  for (const key of APP_SECRET_KEYS) {
    secrets[key] = ecs.Secret.fromSecretsManager(i.appSecret, key);
  }
  return secrets;
}

/** Media bucket access for the API and jobs: presigned POST/GET, HeadObject, tagging, deletes. */
export function grantMedia(role: iam.IGrantable, bucket: s3.IBucket): void {
  bucket.grantReadWrite(role);
  bucket.grantDelete(role);
  role.grantPrincipal.addToPrincipalPolicy(
    new iam.PolicyStatement({
      actions: ['s3:PutObjectTagging', 's3:DeleteObjectTagging', 's3:GetObjectTagging'],
      resources: [bucket.arnForObjects('*')],
    }),
  );
}
