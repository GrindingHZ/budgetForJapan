import { Duration, Stack } from 'aws-cdk-lib';
import * as iam from 'aws-cdk-lib/aws-iam';
import { Construct } from 'constructs';
import { BoLuiConfig } from './config';

/**
 * GitHub Actions OIDC (no static AWS keys in CI). Creates the account's GitHub OIDC
 * provider unless -c githubOidcProviderArn=... points at an existing one.
 */
export function githubOidcProvider(scope: Construct, config: BoLuiConfig): string {
  if (config.githubOidcProviderArn) {
    return config.githubOidcProviderArn;
  }
  const provider = new iam.CfnOIDCProvider(scope, 'GithubOidcProvider', {
    url: 'https://token.actions.githubusercontent.com',
    clientIdList: ['sts.amazonaws.com'],
  });
  return provider.attrArn;
}

/**
 * A role GitHub Actions can assume for this environment. Trusted subjects:
 * the GitHub environment named after config.envName, and (dev only) the main branch.
 */
export function githubRole(
  scope: Construct,
  id: string,
  config: BoLuiConfig,
  providerArn: string,
  description: string,
): iam.Role {
  const repo = config.githubRepo;
  const subjects = [`repo:${repo}:environment:${config.envName}`];
  if (config.envName === 'dev') {
    subjects.push(`repo:${repo}:ref:refs/heads/main`);
  }
  return new iam.Role(scope, id, {
    roleName: `${config.prefix}-${id.replace(/Role$/, '').toLowerCase()}-github`,
    description,
    maxSessionDuration: Duration.hours(1),
    assumedBy: new iam.WebIdentityPrincipal(providerArn, {
      StringEquals: { 'token.actions.githubusercontent.com:aud': 'sts.amazonaws.com' },
      StringLike: { 'token.actions.githubusercontent.com:sub': subjects },
    }),
  });
}

/** ARN of an SSM parameter path prefix in this stack's account/region. */
export function ssmPathArn(stack: Stack, path: string): string {
  return stack.formatArn({
    service: 'ssm',
    resource: 'parameter',
    resourceName: path.replace(/^\//, ''),
  });
}
