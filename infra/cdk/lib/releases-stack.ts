import { CfnOutput, RemovalPolicy, Stack, StackProps } from 'aws-cdk-lib';
import * as iam from 'aws-cdk-lib/aws-iam';
import * as s3 from 'aws-cdk-lib/aws-s3';
import * as ssm from 'aws-cdk-lib/aws-ssm';
import { Construct } from 'constructs';
import { BoLuiConfig, ssmNames } from './config';
import { githubRole, ssmPathArn } from './github-oidc';

export interface ReleasesStackProps extends StackProps {
  readonly config: BoLuiConfig;
  readonly githubOidcProviderArn: string;
}

/**
 * Spec 15.5 Storage (releases) and 15.6: S3 bucket for APKs and android/latest.json.
 * Public read on android/* only; everything else stays private. SSE-S3.
 * The self-updater reads https://<bucket>/android/latest.json (TR-UPD-01).
 */
export class ReleasesStack extends Stack {
  readonly bucket: s3.Bucket;
  readonly releaseRole: iam.Role;

  constructor(scope: Construct, id: string, props: ReleasesStackProps) {
    super(scope, id, props);
    const { config } = props;
    const names = ssmNames(config.envName);

    this.bucket = new s3.Bucket(this, 'ReleasesBucket', {
      encryption: s3.BucketEncryption.S3_MANAGED,
      enforceSSL: true,
      objectOwnership: s3.ObjectOwnership.BUCKET_OWNER_ENFORCED,
      // ACLs stay blocked; only the bucket policy below grants public read.
      blockPublicAccess: new s3.BlockPublicAccess({
        blockPublicAcls: true,
        ignorePublicAcls: true,
        blockPublicPolicy: false,
        restrictPublicBuckets: false,
      }),
      removalPolicy: RemovalPolicy.RETAIN,
    });

    this.bucket.addToResourcePolicy(
      new iam.PolicyStatement({
        sid: 'PublicReadAndroidOnly',
        effect: iam.Effect.ALLOW,
        principals: [new iam.AnyPrincipal()],
        actions: ['s3:GetObject'],
        resources: [this.bucket.arnForObjects('android/*')],
      }),
    );

    const baseUrl = `https://${this.bucket.bucketRegionalDomainName}`;

    // GitHub OIDC role for release-mobile.yml: upload APKs and latest.json under android/.
    this.releaseRole = githubRole(
      this,
      'ReleaseRole',
      config,
      props.githubOidcProviderArn,
      'GitHub Actions APK release upload (OIDC, no static keys)',
    );
    this.releaseRole.addToPolicy(
      new iam.PolicyStatement({
        actions: ['s3:PutObject', 's3:GetObject'],
        resources: [this.bucket.arnForObjects('android/*')],
      }),
    );
    this.releaseRole.addToPolicy(
      new iam.PolicyStatement({ actions: ['s3:ListBucket'], resources: [this.bucket.bucketArn] }),
    );
    this.releaseRole.addToPolicy(
      new iam.PolicyStatement({
        actions: ['ssm:GetParameter'],
        resources: [ssmPathArn(this, `/bolui/${config.envName}/releases/*`)],
      }),
    );

    new ssm.StringParameter(this, 'BucketNameParam', {
      parameterName: names.releasesBucketName,
      stringValue: this.bucket.bucketName,
    });
    new ssm.StringParameter(this, 'BaseUrlParam', {
      parameterName: names.releasesBaseUrl,
      stringValue: baseUrl,
    });

    new CfnOutput(this, 'LatestJsonUrl', { value: `${baseUrl}/android/latest.json` });
    new CfnOutput(this, 'ReleaseRoleArn', { value: this.releaseRole.roleArn });
  }
}
