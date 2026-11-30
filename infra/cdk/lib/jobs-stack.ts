import { Duration, RemovalPolicy, Stack, StackProps } from 'aws-cdk-lib';
import * as cloudwatch from 'aws-cdk-lib/aws-cloudwatch';
import * as cwActions from 'aws-cdk-lib/aws-cloudwatch-actions';
import * as ec2 from 'aws-cdk-lib/aws-ec2';
import * as ecr from 'aws-cdk-lib/aws-ecr';
import * as ecs from 'aws-cdk-lib/aws-ecs';
import * as events from 'aws-cdk-lib/aws-events';
import * as eventsTargets from 'aws-cdk-lib/aws-events-targets';
import * as iam from 'aws-cdk-lib/aws-iam';
import * as logs from 'aws-cdk-lib/aws-logs';
import * as s3 from 'aws-cdk-lib/aws-s3';
import * as scheduler from 'aws-cdk-lib/aws-scheduler';
import * as secretsmanager from 'aws-cdk-lib/aws-secretsmanager';
import * as sns from 'aws-cdk-lib/aws-sns';
import * as ssm from 'aws-cdk-lib/aws-ssm';
import { Construct } from 'constructs';
import { appEnvironment, appSecrets, grantMedia } from './app-container';
import { BoLuiConfig, ssmNames } from './config';
import { githubRole, ssmPathArn } from './github-oidc';

/** Jobs of spec 13.10. Times are MYT (Asia/Kuala_Lumpur). Command: node dist/jobs/<name>.js (TR-JOB-01). */
export const JOBS = [
  {
    name: 'insights-monthly',
    schedule: 'cron(30 0 1 * ? *)',
    description: '1st of month 00:30 MYT',
  },
  { name: 'cleanup-daily', schedule: 'cron(0 3 * * ? *)', description: 'Every day 03:00 MYT' },
  { name: 'account-deletion', schedule: 'rate(15 minutes)', description: 'Every 15 minutes' },
] as const;

export const JOBS_TIMEZONE = 'Asia/Kuala_Lumpur';
export const JOB_CONTAINER = 'job';

export interface JobsStackProps extends StackProps {
  readonly config: BoLuiConfig;
  readonly vpc: ec2.IVpc;
  readonly appSecurityGroup: ec2.ISecurityGroup;
  readonly cluster: ecs.ICluster;
  readonly repository: ecr.IRepository;
  readonly service: ecs.IBaseService;
  readonly mediaBucket: s3.IBucket;
  readonly databaseUrlSecret: secretsmanager.ISecret;
  readonly appSecret: secretsmanager.ISecret;
  readonly alarmTopic: sns.ITopic;
  readonly githubOidcProviderArn: string;
}

/**
 * Spec 15.5 Jobs, TR-JOB-01: EventBridge Scheduler (Asia/Kuala_Lumpur) -> ECS RunTask
 * with a command override, using a jobs task definition built from the API image.
 * Each job takes a Postgres advisory lock, so a double start is harmless.
 * Also: job-failure alarms, and the GitHub OIDC deploy role used by deploy.yml
 * (migrations run as a one-off task of this task definition).
 */
export class JobsStack extends Stack {
  readonly taskDefinition: ecs.FargateTaskDefinition;
  readonly deployRole: iam.Role;

  constructor(scope: Construct, id: string, props: JobsStackProps) {
    super(scope, id, props);
    const { config } = props;
    const names = ssmNames(config.envName);
    const family = `${config.prefix}-jobs`;

    const logGroup = new logs.LogGroup(this, 'JobLogs', {
      logGroupName: `/bolui/${config.envName}/jobs`,
      retention: logs.RetentionDays.ONE_MONTH,
      removalPolicy: RemovalPolicy.DESTROY,
    });

    this.taskDefinition = new ecs.FargateTaskDefinition(this, 'TaskDef', {
      family,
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
    this.taskDefinition.addContainer(JOB_CONTAINER, {
      containerName: JOB_CONTAINER,
      image: ecs.ContainerImage.fromEcrRepository(props.repository, config.envName),
      environment: appEnvironment(inputs),
      secrets: appSecrets(inputs),
      // Overridden per schedule; default is harmless.
      command: ['node', '-e', 'console.log("pass a job command override")'],
      logging: ecs.LogDrivers.awsLogs({ streamPrefix: 'job', logGroup }),
    });
    grantMedia(this.taskDefinition.taskRole, props.mediaBucket);

    const taskDefFamilyArn = this.formatArn({
      service: 'ecs',
      resource: 'task-definition',
      resourceName: `${family}:*`,
    });
    const passRoles = [
      this.taskDefinition.taskRole.roleArn,
      this.taskDefinition.executionRole!.roleArn,
    ];

    // ----- Scheduler -----
    const group = new scheduler.CfnScheduleGroup(this, 'ScheduleGroup', {
      name: `${config.prefix}-jobs`,
    });

    const schedulerRole = new iam.Role(this, 'SchedulerRole', {
      assumedBy: new iam.ServicePrincipal('scheduler.amazonaws.com', {
        conditions: { StringEquals: { 'aws:SourceAccount': this.account } },
      }),
      description: 'EventBridge Scheduler -> ECS RunTask for BoLui jobs',
    });
    schedulerRole.addToPolicy(
      new iam.PolicyStatement({
        actions: ['ecs:RunTask'],
        resources: [taskDefFamilyArn],
        conditions: { ArnEquals: { 'ecs:cluster': props.cluster.clusterArn } },
      }),
    );
    schedulerRole.addToPolicy(
      new iam.PolicyStatement({ actions: ['iam:PassRole'], resources: passRoles }),
    );

    const subnetIds = props.vpc.selectSubnets({
      subnetType: ec2.SubnetType.PRIVATE_WITH_EGRESS,
    }).subnetIds;

    for (const job of JOBS) {
      // Universal target (aws-sdk:ecs:runTask): Input is the RunTask request, so the
      // command override is explicit. Family without revision -> latest ACTIVE revision.
      const input = this.toJsonString({
        Cluster: props.cluster.clusterArn,
        TaskDefinition: family,
        LaunchType: 'FARGATE',
        Count: 1,
        StartedBy: `scheduler-${job.name}`,
        NetworkConfiguration: {
          AwsvpcConfiguration: {
            Subnets: subnetIds,
            SecurityGroups: [props.appSecurityGroup.securityGroupId],
            AssignPublicIp: 'DISABLED',
          },
        },
        Overrides: {
          ContainerOverrides: [
            { Name: JOB_CONTAINER, Command: ['node', `dist/jobs/${job.name}.js`] },
          ],
        },
      });
      const schedule = new scheduler.CfnSchedule(this, `Schedule-${job.name}`, {
        name: `${config.prefix}-${job.name}`,
        groupName: group.name,
        description: `${job.name}: ${job.description}`,
        scheduleExpression: job.schedule,
        scheduleExpressionTimezone: JOBS_TIMEZONE,
        flexibleTimeWindow: { mode: 'OFF' },
        state: 'ENABLED',
        target: {
          arn: 'arn:aws:scheduler:::aws-sdk:ecs:runTask',
          roleArn: schedulerRole.roleArn,
          input,
          retryPolicy: { maximumRetryAttempts: 2, maximumEventAgeInSeconds: 3600 },
        },
      });
      schedule.addResourceDependency(group);
    }

    // ----- Job failure alarms (15.5) -----
    // 1) Scheduler could not start the task.
    new cloudwatch.Alarm(this, 'SchedulerTargetErrorsAlarm', {
      alarmName: `${config.prefix}-jobs-start-failed`,
      alarmDescription: 'EventBridge Scheduler failed to start a BoLui job task',
      metric: new cloudwatch.Metric({
        namespace: 'AWS/Scheduler',
        metricName: 'TargetErrorCount',
        dimensionsMap: { ScheduleGroup: `${config.prefix}-jobs` },
        statistic: 'Sum',
        period: Duration.minutes(15),
      }),
      threshold: 0,
      evaluationPeriods: 1,
      comparisonOperator: cloudwatch.ComparisonOperator.GREATER_THAN_THRESHOLD,
      treatMissingData: cloudwatch.TreatMissingData.NOT_BREACHING,
    }).addAlarmAction(new cwActions.SnsAction(props.alarmTopic));

    // 2) A job task (scheduled or migration) stopped with a non-zero exit code.
    new events.Rule(this, 'JobFailedRule', {
      ruleName: `${config.prefix}-job-failed`,
      description: 'BoLui job task stopped with a non-zero exit code',
      eventPattern: {
        source: ['aws.ecs'],
        detailType: ['ECS Task State Change'],
        detail: {
          clusterArn: [props.cluster.clusterArn],
          group: [`family:${family}`],
          lastStatus: ['STOPPED'],
          containers: { exitCode: [{ 'anything-but': 0 }] },
        },
      },
      targets: [new eventsTargets.SnsTopic(props.alarmTopic)],
    });

    // ----- GitHub OIDC deploy role (deploy.yml): push image, run migrations, roll service -----
    this.deployRole = githubRole(
      this,
      'DeployRole',
      config,
      props.githubOidcProviderArn,
      'GitHub Actions deploy of the BoLui API (OIDC, no static keys)',
    );
    props.repository.grantPullPush(this.deployRole);
    this.deployRole.addToPolicy(
      new iam.PolicyStatement({
        actions: ['ecs:RunTask'],
        resources: [taskDefFamilyArn],
        conditions: { ArnEquals: { 'ecs:cluster': props.cluster.clusterArn } },
      }),
    );
    this.deployRole.addToPolicy(
      new iam.PolicyStatement({
        actions: ['ecs:DescribeTasks', 'ecs:DescribeServices', 'ecs:UpdateService'],
        resources: ['*'],
        conditions: { ArnEquals: { 'ecs:cluster': props.cluster.clusterArn } },
      }),
    );
    this.deployRole.addToPolicy(
      new iam.PolicyStatement({ actions: ['iam:PassRole'], resources: passRoles }),
    );
    this.deployRole.addToPolicy(
      new iam.PolicyStatement({
        actions: ['ssm:GetParameter', 'ssm:GetParameters'],
        resources: [ssmPathArn(this, `/bolui/${config.envName}/*`)],
      }),
    );

    // ----- Outputs for deploy.yml -----
    new ssm.StringParameter(this, 'JobsFamilyParam', {
      parameterName: names.jobsTaskFamily,
      stringValue: family,
    });
    new ssm.StringParameter(this, 'JobsContainerParam', {
      parameterName: names.jobsContainerName,
      stringValue: JOB_CONTAINER,
    });
    new ssm.StringParameter(this, 'JobsSgParam', {
      parameterName: names.jobsSecurityGroupId,
      stringValue: props.appSecurityGroup.securityGroupId,
    });
  }
}
