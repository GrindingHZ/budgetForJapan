#!/usr/bin/env node
// BoLui CDK app. Usage: npx cdk synth -c env=dev   (offline: no lookups, dummy account by default)
// Real deploy: npx cdk deploy --all -c env=dev -c account=<id> -c domain=<domain> -c certificateArn=<arn>
import { App } from 'aws-cdk-lib';
import { buildApp } from '../lib/app';

const app = new App();
buildApp(app);
app.synth();
