import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../features/auth/domain/entities/auth_session.dart';
import '../features/auth/domain/repositories/auth_gateway.dart';
import '../features/insights/domain/entities/insight.dart';
import 'dev_auth_gateway.dart';
import 'dev_insights.dart';

/// The single entry into dev-only code. Call it only inside
/// `if (Env.isDevBuild) { … }` so release builds of staging/prod drop it.
AuthGateway devAuthGatewayFactory({
  required SharedPreferencesAsync prefs,
  required Future<List<DevUser>> Function() listUsers,
}) => DevAuthGateway(prefs: prefs, listUsers: listUsers);

/// Insights "Generate now" (E2E-10). Only inside `if (Env.isDevBuild)`.
Future<GenerateResult> devGenerateInsight(Dio dio, String month) =>
    generateInsightNow(dio, month);
