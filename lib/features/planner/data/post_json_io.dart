import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../domain/goal_plan.dart';

/// Sends JSON and returns the status and the answer.
Future<(int, String)> postJson(
  Uri address, {
  required Map<String, String> headers,
  required Object body,
  required Duration timeout,
}) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
  try {
    return await () async {
      final request = await client.postUrl(address);
      headers.forEach(request.headers.set);
      request.add(utf8.encode(jsonEncode(body)));
      final response = await request.close();
      return (response.statusCode, await utf8.decodeStream(response));
    }().timeout(timeout);
  } on IOException {
    throw const PlannerException(PlannerProblem.offline);
  } on TimeoutException {
    throw const PlannerException(PlannerProblem.busy);
  } finally {
    client.close(force: true);
  }
}
