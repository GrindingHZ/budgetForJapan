import { Stack, StackProps } from 'aws-cdk-lib';
import * as ec2 from 'aws-cdk-lib/aws-ec2';
import * as sns from 'aws-cdk-lib/aws-sns';
import * as subs from 'aws-cdk-lib/aws-sns-subscriptions';
import * as ssm from 'aws-cdk-lib/aws-ssm';
import { Construct } from 'constructs';
import { BoLuiConfig, ssmNames } from './config';
import { githubOidcProvider } from './github-oidc';

export interface NetworkStackProps extends StackProps {
  readonly config: BoLuiConfig;
}

/**
 * Spec 15.5 Network: VPC with 2 AZs, public subnets for the ALB, private subnets
 * for ECS and RDS, one NAT gateway for outbound calls (Clerk, Anthropic, FCM).
 * Also holds the shared security groups and the alarm topic used by the other stacks.
 */
export class NetworkStack extends Stack {
  readonly vpc: ec2.Vpc;
  /** Job tasks (scheduled jobs and migrations). API tasks have their own group in the api stack. */
  readonly appSecurityGroup: ec2.SecurityGroup;
  /** RDS; allows 5432 from job tasks (here) and API tasks (rule in the api stack). */
  readonly dbSecurityGroup: ec2.SecurityGroup;
  readonly alarmTopic: sns.Topic;
  /** GitHub Actions OIDC provider (one per account), used by the deploy and release roles. */
  readonly githubOidcProviderArn: string;

  constructor(scope: Construct, id: string, props: NetworkStackProps) {
    super(scope, id, props);
    const { config } = props;

    this.vpc = new ec2.Vpc(this, 'Vpc', {
      vpcName: `${config.prefix}-vpc`,
      ipAddresses: ec2.IpAddresses.cidr('10.40.0.0/16'),
      // Explicit AZs: no context lookup, so synth works without AWS credentials.
      availabilityZones: config.availabilityZones.slice(0, 2),
      natGateways: 1,
      subnetConfiguration: [
        { name: 'public', subnetType: ec2.SubnetType.PUBLIC, cidrMask: 24 },
        { name: 'private', subnetType: ec2.SubnetType.PRIVATE_WITH_EGRESS, cidrMask: 22 },
      ],
    });

    // Gateway endpoint keeps S3 traffic (media, ECR layers) off the NAT gateway.
    this.vpc.addGatewayEndpoint('S3Endpoint', { service: ec2.GatewayVpcEndpointAwsService.S3 });

    this.appSecurityGroup = new ec2.SecurityGroup(this, 'AppSg', {
      vpc: this.vpc,
      description: 'BoLui job tasks',
      allowAllOutbound: true,
    });

    this.dbSecurityGroup = new ec2.SecurityGroup(this, 'DbSg', {
      vpc: this.vpc,
      description: 'BoLui RDS PostgreSQL',
      allowAllOutbound: false,
    });
    this.dbSecurityGroup.addIngressRule(
      this.appSecurityGroup,
      ec2.Port.tcp(5432),
      'Postgres from job tasks',
    );

    this.alarmTopic = new sns.Topic(this, 'AlarmTopic', {
      topicName: `${config.prefix}-alarms`,
      displayName: `BoLui ${config.envName} alarms`,
    });
    if (config.alarmEmail) {
      this.alarmTopic.addSubscription(new subs.EmailSubscription(config.alarmEmail));
    }

    this.githubOidcProviderArn = githubOidcProvider(this, config);

    new ssm.StringParameter(this, 'PrivateSubnetIdsParam', {
      parameterName: ssmNames(config.envName).privateSubnetIds,
      stringValue: this.vpc.privateSubnets.map((s) => s.subnetId).join(','),
    });
  }
}
