import { CfnOutput, Duration, RemovalPolicy, Stack, StackProps } from 'aws-cdk-lib';
import * as acm from 'aws-cdk-lib/aws-certificatemanager';
import * as cloudwatch from 'aws-cdk-lib/aws-cloudwatch';
import * as cwActions from 'aws-cdk-lib/aws-cloudwatch-actions';
import * as ec2 from 'aws-cdk-lib/aws-ec2';
import * as ecr from 'aws-cdk-lib/aws-ecr';
import * as ecs from 'aws-cdk-lib/aws-ecs';
import * as elbv2 from 'aws-cdk-lib/aws-elasticloadbalancingv2';
import * as logs from 'aws-cdk-lib/aws-logs';
import * as route53 from 'aws-cdk-lib/aws-route53';
import * as route53Targets from 'aws-cdk-lib/aws-route53-targets';
import * as s3 from 'aws-cdk-lib/aws-s3';
import * as secretsmanager from 'aws-cdk-lib/aws-secretsmanager';
import * as sns from 'aws-cdk-lib/aws-sns';
import * as ssm from 'aws-cdk-lib/aws-ssm';
import { Construct } from 'constructs';
import { appEnvironment, appSecrets, grantMedia } from './app-container';
import { BoLuiConfig, ssmNames } from './config';

export interface ApiStackProps extends StackProps {
  readonly config: BoLuiConfig;
  readonly vpc: ec2.IVpc;
  readonly dbSecurityGroup: ec2.ISecurityGroup;
  readonly mediaBucket: s3.IBucket;
  readonly databaseUrlSecret: secretsmanager.ISecret;
  readonly appSecret: secretsmanager.ISecret;
  readonly alarmTopic: sns.ITopic;
}

/** Name of the API container in the task definition. */
export const API_CONTAINER = 'api';

/**
 * Spec 15.5 API + Images + Monitoring, TR-NET-07:
 * ECR repository "api"; ECS Fargate service (2 tasks, 0.5 vCPU / 1 GB) behind an
 * internet-facing ALB with ACM certificate, TLS 1.2+, HTTP -> HTTPS redirect,
 * health check /health; logs 30 days; alarms 5xx > 2% and p95 > 1 s.
 *
 * The task definition uses the mutable image tag :<env>. deploy.yml pushes that tag
 * and forces a new deployment, so CDK stays the owner of the task definition.
 */
export class ApiStack extends Stack {
  readonly repository: ecr.Repository;
  readonly cluster: ecs.Cluster;
  readonly service: ecs.FargateService;
  readonly loadBalancer: elbv2.ApplicationLoadBalancer;

  constructor(scope: Construct, id: string, props: ApiStackProps) {
    super(scope, id, props);
    const { config } = props;
    const names = ssmNames(config.envName);

    this.repository = new ecr.Repository(this, 'Repository', {
      repositoryName: 'api',
      imageScanOnPush: true,
      removalPolicy: RemovalPolicy.RETAIN,
      lifecycleRules: [
        { description: 'Keep the last 30 images', maxImageCount: 30, rulePriority: 1 },
      ],
    });

    this.cluster = new ecs.Cluster(this, 'Cluster', {
      clusterName: `${config.prefix}`,
      vpc: props.vpc,
      containerInsightsV2: ecs.ContainerInsights.ENABLED,
    });

    const logGroup = new logs.LogGroup(this, 'ApiLogs', {
      logGroupName: `/bolui/${config.envName}/api`,
      retention: logs.RetentionDays.ONE_MONTH,
      removalPolicy: RemovalPolicy.DESTROY,
    });

    const taskDefinition = new ecs.FargateTaskDefinition(this, 'TaskDef', {
      family: `${config.prefix}-api`,
      cpu: 512,
      memoryLimitMiB: 1024,
      runtimePlatform: {
        cpuArchitecture: ecs.CpuArchitecture.X86_64,
        operatingSystemFamily: ecs.OperatingSystemFamily.LINUX,
      },
    });

    const inputs = {
      config,
      mediaBucket: props.mediaBucket,
      databaseUrlSecret: props.databaseUrlSecret,
      appSecret: props.appSecret,
    };
    taskDefinition.addContainer(API_CONTAINER, {
      containerName: API_CONTAINER,
      image: ecs.ContainerImage.fromEcrRepository(this.repository, config.envName),
      environment: appEnvironment(inputs),
      secrets: appSecrets(inputs),
      portMappings: [{ containerPort: 3000, protocol: ecs.Protocol.TCP }],
      logging: ecs.LogDrivers.awsLogs({ streamPrefix: 'api', logGroup }),
      readonlyRootFilesystem: false,
      stopTimeout: Duration.seconds(30),
    });
    grantMedia(taskDefinition.taskRole, props.mediaBucket);

    // The service has its own security group in this stack, so the ALB -> task rule
    // and the task -> RDS rule live here and no reference points back at this stack.
    const serviceSg = new ec2.SecurityGroup(this, 'ServiceSg', {
      vpc: props.vpc,
      description: 'BoLui API tasks',
      allowAllOutbound: true,
    });
    new ec2.CfnSecurityGroupIngress(this, 'DbFromApi', {
      groupId: props.dbSecurityGroup.securityGroupId,
      sourceSecurityGroupId: serviceSg.securityGroupId,
      ipProtocol: 'tcp',
      fromPort: 5432,
      toPort: 5432,
      description: 'Postgres from API tasks',
    });

    this.service = new ecs.FargateService(this, 'Service', {
      serviceName: `${config.prefix}-api`,
      cluster: this.cluster,
      taskDefinition,
      desiredCount: config.apiDesiredCount,
      assignPublicIp: false,
      vpcSubnets: { subnetType: ec2.SubnetType.PRIVATE_WITH_EGRESS },
      securityGroups: [serviceSg],
      minHealthyPercent: 100,
      maxHealthyPercent: 200,
      circuitBreaker: { enable: true, rollback: true },
      healthCheckGracePeriod: Duration.seconds(60),
      enableExecuteCommand: config.envName === 'dev',
    });

    const albSg = new ec2.SecurityGroup(this, 'AlbSg', {
      vpc: props.vpc,
      description: 'BoLui API load balancer',
      allowAllOutbound: false,
    });
    albSg.addIngressRule(ec2.Peer.anyIpv4(), ec2.Port.tcp(443), 'HTTPS');
    albSg.addIngressRule(ec2.Peer.anyIpv4(), ec2.Port.tcp(80), 'HTTP (redirected to HTTPS)');
    // ALB -> tasks on 3000 is added by addTargets() below (both groups live in this stack).

    this.loadBalancer = new elbv2.ApplicationLoadBalancer(this, 'Alb', {
      loadBalancerName: `${config.prefix}-api`,
      vpc: props.vpc,
      internetFacing: true,
      vpcSubnets: { subnetType: ec2.SubnetType.PUBLIC },
      securityGroup: albSg,
      dropInvalidHeaderFields: true,
      idleTimeout: Duration.seconds(65),
    });

    const certificate = acm.Certificate.fromCertificateArn(
      this,
      'Certificate',
      config.certificateArn,
    );
    const https = this.loadBalancer.addListener('Https', {
      port: 443,
      protocol: elbv2.ApplicationProtocol.HTTPS,
      certificates: [certificate],
      sslPolicy: elbv2.SslPolicy.RECOMMENDED_TLS, // TLS 1.2 and 1.3 only
      open: false,
    });
    this.loadBalancer.addListener('Http', {
      port: 80,
      protocol: elbv2.ApplicationProtocol.HTTP,
      open: false,
      defaultAction: elbv2.ListenerAction.redirect({
        protocol: 'HTTPS',
        port: '443',
        permanent: true,
      }),
    });

    const targetGroup = https.addTargets('Api', {
      targetGroupName: `${config.prefix}-api`,
      port: 3000,
      protocol: elbv2.ApplicationProtocol.HTTP,
      targets: [this.service],
      deregistrationDelay: Duration.seconds(30),
      healthCheck: {
        path: '/health',
        healthyHttpCodes: '200',
        interval: Duration.seconds(15),
        timeout: Duration.seconds(5),
        healthyThresholdCount: 2,
        unhealthyThresholdCount: 3,
      },
    });

    if (config.hostedZoneId && config.hostedZoneName) {
      const zone = route53.HostedZone.fromHostedZoneAttributes(this, 'Zone', {
        hostedZoneId: config.hostedZoneId,
        zoneName: config.hostedZoneName,
      });
      new route53.ARecord(this, 'ApiAlias', {
        zone,
        recordName: config.apiHostname,
        target: route53.RecordTarget.fromAlias(
          new route53Targets.LoadBalancerTarget(this.loadBalancer),
        ),
      });
    }

    // ----- Alarms (15.5) -----
    const alarmAction = new cwActions.SnsAction(props.alarmTopic);
    const period = Duration.minutes(5);
    const lbMetric = (metricName: string) =>
      this.loadBalancer.metrics.custom(metricName, { statistic: 'Sum', period });

    const errorRate = new cloudwatch.MathExpression({
      label: '5xx rate (%)',
      expression: 'IF(requests > 0, 100 * (target5xx + elb5xx) / requests, 0)',
      usingMetrics: {
        target5xx: lbMetric('HTTPCode_Target_5XX_Count'),
        elb5xx: lbMetric('HTTPCode_ELB_5XX_Count'),
        requests: lbMetric('RequestCount'),
      },
      period,
    });
    new cloudwatch.Alarm(this, 'Api5xxRateAlarm', {
      alarmName: `${config.prefix}-api-5xx-rate`,
      alarmDescription: 'API 5xx responses above 2% of requests',
      metric: errorRate,
      threshold: 2,
      evaluationPeriods: 2,
      comparisonOperator: cloudwatch.ComparisonOperator.GREATER_THAN_THRESHOLD,
      treatMissingData: cloudwatch.TreatMissingData.NOT_BREACHING,
    }).addAlarmAction(alarmAction);

    new cloudwatch.Alarm(this, 'ApiP95LatencyAlarm', {
      alarmName: `${config.prefix}-api-p95-latency`,
      alarmDescription: 'API p95 target response time above 1 second',
      metric: targetGroup.metrics.targetResponseTime({ statistic: 'p95', period }),
      threshold: 1,
      evaluationPeriods: 3,
      comparisonOperator: cloudwatch.ComparisonOperator.GREATER_THAN_THRESHOLD,
      treatMissingData: cloudwatch.TreatMissingData.NOT_BREACHING,
    }).addAlarmAction(alarmAction);

    // ----- Outputs for deploy.yml -----
    new ssm.StringParameter(this, 'ClusterNameParam', {
      parameterName: names.clusterName,
      stringValue: this.cluster.clusterName,
    });
    new ssm.StringParameter(this, 'ServiceNameParam', {
      parameterName: names.serviceName,
      stringValue: this.service.serviceName,
    });
    new ssm.StringParameter(this, 'EcrRepoUriParam', {
      parameterName: names.ecrRepoUri,
      stringValue: this.repository.repositoryUri,
    });

    new CfnOutput(this, 'AlbDnsName', {
      value: this.loadBalancer.loadBalancerDnsName,
      description: `Point ${config.apiHostname} (CNAME/alias) here`,
    });
    new CfnOutput(this, 'ApiUrl', { value: `https://${config.apiHostname}` });
    new CfnOutput(this, 'EcrRepositoryUri', { value: this.repository.repositoryUri });
  }
}
