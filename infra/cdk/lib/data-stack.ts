import { Duration, Fn, RemovalPolicy, SecretValue, Stack, StackProps } from 'aws-cdk-lib';
import * as cloudwatch from 'aws-cdk-lib/aws-cloudwatch';
import * as cwActions from 'aws-cdk-lib/aws-cloudwatch-actions';
import * as ec2 from 'aws-cdk-lib/aws-ec2';
import * as rds from 'aws-cdk-lib/aws-rds';
import * as s3 from 'aws-cdk-lib/aws-s3';
import * as secretsmanager from 'aws-cdk-lib/aws-secretsmanager';
import * as sns from 'aws-cdk-lib/aws-sns';
import { Construct } from 'constructs';
import { BoLuiConfig } from './config';

export interface DataStackProps extends StackProps {
  readonly config: BoLuiConfig;
  readonly vpc: ec2.IVpc;
  readonly dbSecurityGroup: ec2.ISecurityGroup;
  readonly alarmTopic: sns.ITopic;
}

/** Keys of the application secret, injected as ECS task secrets (spec 13.11, 15.5). */
export const APP_SECRET_KEYS = [
  'CLERK_SECRET_KEY',
  'CLERK_JWT_KEY',
  'CLERK_WEBHOOK_SECRET',
  'ANTHROPIC_API_KEY',
  'CROWD_HASH_SECRET',
  'FCM_SERVICE_ACCOUNT_JSON',
] as const;

// RDS default exclusions plus characters that need escaping in a URL userinfo.
const DB_PASSWORD_EXCLUDE = ' %+~`#$&*()|[]{}:;<>?!\'/@"\\=^,.';

/**
 * Spec 15.5 Database + Storage + Secrets:
 * RDS PostgreSQL 16 db.t4g.small, encrypted, 7-day backups, single AZ;
 * Secrets Manager for DB credentials, DATABASE_URL and app secrets;
 * S3 media bucket, private, SSE-S3, orphan lifecycle (TR-MED-02).
 */
export class DataStack extends Stack {
  readonly database: rds.DatabaseInstance;
  /** Full DATABASE_URL, built from the generated credentials (never in the template). */
  readonly databaseUrlSecret: secretsmanager.Secret;
  /** Clerk, Anthropic, crowd hash, FCM. Values are filled in by an operator (runbook). */
  readonly appSecret: secretsmanager.Secret;
  readonly mediaBucket: s3.Bucket;

  constructor(scope: Construct, id: string, props: DataStackProps) {
    super(scope, id, props);
    const { config } = props;
    const isProd = config.envName === 'prod';

    this.database = new rds.DatabaseInstance(this, 'Postgres', {
      instanceIdentifier: `${config.prefix}-postgres`,
      engine: rds.DatabaseInstanceEngine.postgres({ version: rds.PostgresEngineVersion.VER_16 }),
      instanceType: ec2.InstanceType.of(ec2.InstanceClass.T4G, ec2.InstanceSize.SMALL),
      vpc: props.vpc,
      vpcSubnets: { subnetType: ec2.SubnetType.PRIVATE_WITH_EGRESS },
      securityGroups: [props.dbSecurityGroup],
      databaseName: 'bolui',
      credentials: rds.Credentials.fromGeneratedSecret('bolui', {
        secretName: `${config.prefix}/rds-credentials`,
        excludeCharacters: DB_PASSWORD_EXCLUDE,
      }),
      multiAz: false, // single AZ for the hackathon (Multi-AZ later)
      storageEncrypted: true,
      allocatedStorage: 20,
      maxAllocatedStorage: 100,
      storageType: rds.StorageType.GP3,
      backupRetention: Duration.days(7),
      publiclyAccessible: false,
      autoMinorVersionUpgrade: true,
      cloudwatchLogsExports: ['postgresql'],
      deletionProtection: isProd,
      removalPolicy: isProd ? RemovalPolicy.RETAIN : RemovalPolicy.SNAPSHOT,
    });

    const password = this.database.secret!.secretValueFromJson('password').unsafeUnwrap();
    this.databaseUrlSecret = new secretsmanager.Secret(this, 'DatabaseUrlSecret', {
      secretName: `${config.prefix}/database-url`,
      description: 'DATABASE_URL for the BoLui API and jobs (resolved by CloudFormation at deploy)',
      // Dynamic reference: CloudFormation resolves the password; the template holds only the reference.
      // sslmode=no-verify: TLS to RDS inside the VPC without bundling the RDS CA.
      secretStringValue: SecretValue.unsafePlainText(
        Fn.join('', [
          'postgres://bolui:',
          password,
          '@',
          this.database.dbInstanceEndpointAddress,
          ':',
          this.database.dbInstanceEndpointPort,
          '/bolui?sslmode=no-verify',
        ]),
      ),
    });

    this.appSecret = new secretsmanager.Secret(this, 'AppSecret', {
      secretName: `${config.prefix}/app`,
      description:
        'BoLui API secrets (13.11). Fill Clerk, Anthropic and FCM values after the first deploy.',
      generateSecretString: {
        secretStringTemplate: JSON.stringify(
          Object.fromEntries(
            APP_SECRET_KEYS.filter((k) => k !== 'CROWD_HASH_SECRET').map((k) => [k, '']),
          ),
        ),
        generateStringKey: 'CROWD_HASH_SECRET',
        passwordLength: 48,
        excludePunctuation: true,
      },
    });

    this.mediaBucket = new s3.Bucket(this, 'MediaBucket', {
      encryption: s3.BucketEncryption.S3_MANAGED,
      blockPublicAccess: s3.BlockPublicAccess.BLOCK_ALL,
      enforceSSL: true,
      versioned: false,
      objectOwnership: s3.ObjectOwnership.BUCKET_OWNER_ENFORCED,
      removalPolicy: RemovalPolicy.RETAIN,
      lifecycleRules: [
        {
          // TR-MED-02: uploads are tagged orphan=true; the tag is removed when the post is created.
          id: 'expire-orphan-post-photos',
          enabled: true,
          prefix: 'posts/',
          tagFilters: { orphan: 'true' },
          expiration: Duration.days(1),
        },
        {
          id: 'abort-incomplete-uploads',
          enabled: true,
          abortIncompleteMultipartUploadAfter: Duration.days(1),
        },
      ],
    });

    // Monitoring (15.5): RDS CPU > 80%.
    new cloudwatch.Alarm(this, 'RdsCpuAlarm', {
      alarmName: `${config.prefix}-rds-cpu-high`,
      alarmDescription: 'RDS CPU above 80% for 15 minutes',
      metric: this.database.metricCPUUtilization({ period: Duration.minutes(5) }),
      threshold: 80,
      evaluationPeriods: 3,
      comparisonOperator: cloudwatch.ComparisonOperator.GREATER_THAN_THRESHOLD,
      treatMissingData: cloudwatch.TreatMissingData.NOT_BREACHING,
    }).addAlarmAction(new cwActions.SnsAction(props.alarmTopic));
  }
}
