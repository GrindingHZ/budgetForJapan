import { App } from 'aws-cdk-lib';
import { Match, Template } from 'aws-cdk-lib/assertions';
import { buildApp, BoLuiStacks } from '../lib/app';
import { JOBS, JOBS_TIMEZONE } from '../lib/jobs-stack';

function synth(env: 'dev' | 'prod', extra: Record<string, unknown> = {}): BoLuiStacks {
  const app = new App({ context: { env, ...extra } });
  return buildApp(app);
}

describe('config', () => {
  it('refuses to synth without -c env', () => {
    expect(() => buildApp(new App())).toThrow(/env=dev/);
  });

  it('uses ap-southeast-5 and the dummy account offline', () => {
    const s = synth('dev');
    expect(s.config.region).toBe('ap-southeast-5');
    expect(s.network.account).toBe('111111111111');
    expect(s.config.apiHostname).toBe('api-dev.bolui.example');
    expect(synth('prod', { domain: 'bolui.my' }).config.apiHostname).toBe('api.bolui.my');
  });
});

describe('network stack (15.5 Network)', () => {
  const t = Template.fromStack(synth('dev').network);

  it('has a VPC with 2 public and 2 private subnets and 1 NAT gateway', () => {
    t.resourceCountIs('AWS::EC2::VPC', 1);
    t.resourceCountIs('AWS::EC2::Subnet', 4);
    t.resourceCountIs('AWS::EC2::NatGateway', 1);
    t.hasResourceProperties('AWS::EC2::Subnet', {
      AvailabilityZone: 'ap-southeast-5a',
      MapPublicIpOnLaunch: true,
    });
    t.hasResourceProperties('AWS::EC2::Subnet', {
      AvailabilityZone: 'ap-southeast-5b',
      MapPublicIpOnLaunch: false,
    });
  });

  it('allows Postgres only from the app security group', () => {
    t.hasResourceProperties('AWS::EC2::SecurityGroupIngress', {
      IpProtocol: 'tcp',
      FromPort: 5432,
      ToPort: 5432,
      SourceSecurityGroupId: Match.anyValue(),
    });
  });

  it('creates the GitHub OIDC provider unless one is given', () => {
    t.resourceCountIs('AWS::IAM::OIDCProvider', 1);
    const t2 = Template.fromStack(
      synth('dev', {
        githubOidcProviderArn:
          'arn:aws:iam::111111111111:oidc-provider/token.actions.githubusercontent.com',
      }).network,
    );
    t2.resourceCountIs('AWS::IAM::OIDCProvider', 0);
  });
});

describe('data stack (15.5 Database, Storage, Secrets; TR-MED-02)', () => {
  const t = Template.fromStack(synth('dev').data);

  it('runs RDS PostgreSQL 16 on db.t4g.small, encrypted, 7-day backups, single AZ', () => {
    t.hasResourceProperties('AWS::RDS::DBInstance', {
      Engine: 'postgres',
      EngineVersion: '16',
      DBInstanceClass: 'db.t4g.small',
      StorageEncrypted: true,
      BackupRetentionPeriod: 7,
      MultiAZ: false,
      PubliclyAccessible: false,
      DBName: 'bolui',
    });
  });

  it('keeps credentials, DATABASE_URL and app secrets in Secrets Manager', () => {
    t.resourceCountIs('AWS::SecretsManager::Secret', 3);
    t.hasResourceProperties('AWS::SecretsManager::Secret', { Name: 'bolui-dev/database-url' });
    t.hasResourceProperties('AWS::SecretsManager::Secret', {
      Name: 'bolui-dev/app',
      GenerateSecretString: Match.objectLike({ GenerateStringKey: 'CROWD_HASH_SECRET' }),
    });
  });

  it('media bucket is private, SSE-S3, and expires orphan uploads under posts/ after 1 day', () => {
    t.hasResourceProperties('AWS::S3::Bucket', {
      BucketEncryption: {
        ServerSideEncryptionConfiguration: [
          { ServerSideEncryptionByDefault: { SSEAlgorithm: 'AES256' } },
        ],
      },
      PublicAccessBlockConfiguration: {
        BlockPublicAcls: true,
        BlockPublicPolicy: true,
        IgnorePublicAcls: true,
        RestrictPublicBuckets: true,
      },
      LifecycleConfiguration: {
        Rules: Match.arrayWith([
          Match.objectLike({
            Prefix: 'posts/',
            TagFilters: [{ Key: 'orphan', Value: 'true' }],
            ExpirationInDays: 1,
            Status: 'Enabled',
          }),
        ]),
      },
    });
    // No CORS: the Android app is not a browser (spec 12.8).
    t.hasResourceProperties('AWS::S3::Bucket', { CorsConfiguration: Match.absent() });
  });

  it('alarms on RDS CPU above 80%', () => {
    t.hasResourceProperties('AWS::CloudWatch::Alarm', {
      MetricName: 'CPUUtilization',
      Namespace: 'AWS/RDS',
      Threshold: 80,
      ComparisonOperator: 'GreaterThanThreshold',
    });
  });

  it('protects the prod database from deletion', () => {
    Template.fromStack(synth('prod').data).hasResource('AWS::RDS::DBInstance', {
      DeletionPolicy: 'Retain',
      Properties: Match.objectLike({ DeletionProtection: true }),
    });
  });
});

describe('api stack (15.5 API, Images, Monitoring; TR-NET-07)', () => {
  const t = Template.fromStack(synth('dev').api);

  it('has ECR repository "api"', () => {
    t.hasResourceProperties('AWS::ECR::Repository', { RepositoryName: 'api' });
  });

  it('runs 2 Fargate tasks with 0.5 vCPU and 1 GB', () => {
    t.hasResourceProperties('AWS::ECS::TaskDefinition', {
      Family: 'bolui-dev-api',
      Cpu: '512',
      Memory: '1024',
      RequiresCompatibilities: ['FARGATE'],
    });
    t.hasResourceProperties('AWS::ECS::Service', {
      DesiredCount: 2,
      LaunchType: 'FARGATE',
      DeploymentConfiguration: Match.objectLike({
        DeploymentCircuitBreaker: { Enable: true, Rollback: true },
      }),
    });
  });

  it('injects config as env (13.11) and secrets from Secrets Manager', () => {
    const container = Match.objectLike({
      Name: 'api',
      Environment: Match.arrayWith([
        { Name: 'NODE_ENV', Value: 'production' },
        { Name: 'AUTH_MODE', Value: 'clerk' },
        { Name: 'AWS_REGION', Value: 'ap-southeast-5' },
        { Name: 'APP_ENV', Value: 'staging' },
        { Name: 'AI_PROVIDER', Value: 'anthropic' },
        { Name: 'AI_GUESS_MODEL', Value: 'claude-haiku-5-5' },
        { Name: 'AI_INSIGHT_MODEL', Value: 'claude-opus-5-5' },
      ]),
      Secrets: Match.arrayWith([
        Match.objectLike({ Name: 'DATABASE_URL' }),
        Match.objectLike({ Name: 'CLERK_SECRET_KEY' }),
        Match.objectLike({ Name: 'ANTHROPIC_API_KEY' }),
        Match.objectLike({ Name: 'CROWD_HASH_SECRET' }),
        Match.objectLike({ Name: 'FCM_SERVICE_ACCOUNT_JSON' }),
      ]),
    });
    t.hasResourceProperties('AWS::ECS::TaskDefinition', { ContainerDefinitions: [container] });
  });

  it('never sets LocalStack-only S3 variables on AWS (TR-NET-04)', () => {
    const defs = t.findResources('AWS::ECS::TaskDefinition');
    const json = JSON.stringify(defs);
    expect(json).not.toContain('S3_ENDPOINT');
    expect(json).not.toContain('S3_PUBLIC_ENDPOINT');
    expect(json).not.toContain('S3_FORCE_PATH_STYLE');
    expect(json).not.toContain('"AUTH_MODE","Value":"dev"');
  });

  it('serves HTTPS with TLS 1.2+ and redirects HTTP to HTTPS', () => {
    t.hasResourceProperties('AWS::ElasticLoadBalancingV2::Listener', {
      Port: 443,
      Protocol: 'HTTPS',
      SslPolicy: 'ELBSecurityPolicy-TLS13-1-2-2021-06',
      Certificates: [{ CertificateArn: Match.stringLikeRegexp('^arn:aws:acm:ap-southeast-5:') }],
    });
    t.hasResourceProperties('AWS::ElasticLoadBalancingV2::Listener', {
      Port: 80,
      Protocol: 'HTTP',
      DefaultActions: [
        {
          Type: 'redirect',
          RedirectConfig: { Protocol: 'HTTPS', Port: '443', StatusCode: 'HTTP_301' },
        },
      ],
    });
  });

  it('health-checks /health', () => {
    t.hasResourceProperties('AWS::ElasticLoadBalancingV2::TargetGroup', {
      HealthCheckPath: '/health',
      Port: 3000,
      TargetType: 'ip',
    });
  });

  it('keeps logs for 30 days', () => {
    t.hasResourceProperties('AWS::Logs::LogGroup', {
      LogGroupName: '/bolui/dev/api',
      RetentionInDays: 30,
    });
  });

  it('alarms on 5xx rate above 2% and p95 latency above 1 s', () => {
    t.hasResourceProperties('AWS::CloudWatch::Alarm', {
      AlarmName: 'bolui-dev-api-5xx-rate',
      Threshold: 2,
      Metrics: Match.arrayWith([
        Match.objectLike({ Expression: Match.stringLikeRegexp('target5xx') }),
      ]),
    });
    t.hasResourceProperties('AWS::CloudWatch::Alarm', {
      AlarmName: 'bolui-dev-api-p95-latency',
      MetricName: 'TargetResponseTime',
      ExtendedStatistic: 'p95',
      Threshold: 1,
    });
  });

  it('publishes names for deploy.yml in SSM', () => {
    for (const name of [
      '/bolui/dev/api/cluster-name',
      '/bolui/dev/api/service-name',
      '/bolui/dev/api/ecr-repo-uri',
    ]) {
      t.hasResourceProperties('AWS::SSM::Parameter', { Name: name });
    }
  });
});

describe('jobs stack (13.10, TR-JOB-01)', () => {
  const t = Template.fromStack(synth('dev').jobs);

  it('schedules the three jobs in Asia/Kuala_Lumpur', () => {
    t.resourceCountIs('AWS::Scheduler::Schedule', 3);
    expect(JOBS.map((j) => j.schedule)).toEqual([
      'cron(30 0 1 * ? *)',
      'cron(0 3 * * ? *)',
      'rate(15 minutes)',
    ]);
    for (const job of JOBS) {
      t.hasResourceProperties('AWS::Scheduler::Schedule', {
        Name: `bolui-dev-${job.name}`,
        ScheduleExpression: job.schedule,
        ScheduleExpressionTimezone: JOBS_TIMEZONE,
        FlexibleTimeWindow: { Mode: 'OFF' },
        Target: Match.objectLike({ Arn: 'arn:aws:scheduler:::aws-sdk:ecs:runTask' }),
      });
    }
  });

  it('overrides the command with node dist/jobs/<name>.js', () => {
    const schedules = t.findResources('AWS::Scheduler::Schedule');
    const inputs = JSON.stringify(schedules);
    for (const job of JOBS) {
      expect(inputs).toContain(`dist/jobs/${job.name}.js`);
    }
  });

  it('uses a jobs task definition from the same image', () => {
    t.hasResourceProperties('AWS::ECS::TaskDefinition', {
      Family: 'bolui-dev-jobs',
      Cpu: '512',
      Memory: '1024',
      ContainerDefinitions: [Match.objectLike({ Name: 'job' })],
    });
  });

  it('alarms on job failures', () => {
    t.hasResourceProperties('AWS::CloudWatch::Alarm', {
      Namespace: 'AWS/Scheduler',
      MetricName: 'TargetErrorCount',
    });
    t.hasResourceProperties('AWS::Events::Rule', {
      EventPattern: Match.objectLike({
        'detail-type': ['ECS Task State Change'],
        detail: Match.objectLike({ lastStatus: ['STOPPED'], group: ['family:bolui-dev-jobs'] }),
      }),
    });
  });

  it('has a GitHub OIDC deploy role scoped to this repo', () => {
    t.hasResourceProperties('AWS::IAM::Role', {
      AssumeRolePolicyDocument: Match.objectLike({
        Statement: Match.arrayWith([
          Match.objectLike({
            Action: 'sts:AssumeRoleWithWebIdentity',
            Condition: Match.objectLike({
              StringLike: {
                'token.actions.githubusercontent.com:sub': Match.arrayWith([
                  'repo:bolui-app/bolui:environment:dev',
                ]),
              },
            }),
          }),
        ]),
      }),
    });
  });
});

describe('releases stack (15.6, TR-UPD-01)', () => {
  const t = Template.fromStack(synth('prod').releases);

  it('allows public read on android/* only', () => {
    t.hasResourceProperties('AWS::S3::BucketPolicy', {
      PolicyDocument: Match.objectLike({
        Statement: Match.arrayWith([
          Match.objectLike({
            Sid: 'PublicReadAndroidOnly',
            Effect: 'Allow',
            Principal: { AWS: '*' },
            Action: 's3:GetObject',
            Resource: {
              'Fn::Join': [
                '',
                [Match.objectLike({ 'Fn::GetAtt': Match.anyValue() }), '/android/*'],
              ],
            },
          }),
        ]),
      }),
    });
    // No other public Allow statement (the enforceSSL Deny is fine).
    const statements = Object.values(t.findResources('AWS::S3::BucketPolicy')).flatMap(
      (r) =>
        (r as { Properties: { PolicyDocument: { Statement: Array<Record<string, unknown>> } } })
          .Properties.PolicyDocument.Statement,
    );
    const publicAllows = statements.filter(
      (st) => st.Effect === 'Allow' && JSON.stringify(st.Principal) === '{"AWS":"*"}',
    );
    expect(publicAllows).toHaveLength(1);
  });

  it('is SSE-S3 encrypted and blocks public ACLs', () => {
    t.hasResourceProperties('AWS::S3::Bucket', {
      BucketEncryption: {
        ServerSideEncryptionConfiguration: [
          { ServerSideEncryptionByDefault: { SSEAlgorithm: 'AES256' } },
        ],
      },
      PublicAccessBlockConfiguration: { BlockPublicAcls: true, IgnorePublicAcls: true },
    });
  });

  it('publishes the bucket name and base URL for release-mobile.yml', () => {
    t.hasResourceProperties('AWS::SSM::Parameter', { Name: '/bolui/prod/releases/bucket-name' });
    t.hasResourceProperties('AWS::SSM::Parameter', { Name: '/bolui/prod/releases/base-url' });
  });
});
