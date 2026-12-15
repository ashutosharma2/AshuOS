import 'dart:convert';

import '../../goals/domain/goal.dart';
import '../../habits/domain/habit.dart';
import '../domain/goal_plan.dart';
import 'post_json_web.dart' if (dart.library.io) 'post_json_io.dart';

typedef PostJson = Future<(int, String)> Function(
  Uri address, {
  required Map<String, String> headers,
  required Object body,
  required Duration timeout,
});

/// Asks Claude for a plan (ADR-010). Only the goal's title, its reason and its
/// area of life are sent.
class ApiPlanner implements GoalPlanner {
  const ApiPlanner(this._vault, {this._post = postJson});

  final KeyVault _vault;
  final PostJson _post;

  static final _address = Uri.parse('https://api.anthropic.com/v1/messages');

  static const _instructions = '''
You plan one person's goals inside their private app. They start from zero unless the goal says otherwise, and have about four hours a week.

Make the plan you would give a friend: specific to this goal, realistic, and in an order that works.

Milestones: four to six checkpoints in the order they are reached. "title" is a short name of six words at most. "done_when" is one short sentence that starts with "I can" or "I have", and is clearly true or not. For an exam, use its real topic areas, then a full practice exam. The last milestone is close to the goal itself, not a repeat of it.

System: the routine that carries this goal week after week. A system runs: it has days, something to do each time, and it goes on until the goal is reached. "title" is a name of four words at most, such as "Evening study". "purpose" is one short sentence on what it does for the goal.

"habits" are the one or two things the system repeats, three at most. Add a second only when it does a different job, such as a weekly review. For each habit:
- "title": five words at most, starting with a verb.
- "days": the days that suit it, spread over the week with rest between hard sessions. Together, the habits fit in about four hours a week.
- "minutes": how long one session takes.
- "steps": two to four short steps for every single session, in order, with minutes where they help. They must still make sense in the tenth week, so describe the method and not today's topic.
- "small_version": what still counts on a hard day, in five minutes or less.

Tasks: only the first three or four one-time steps, for the first milestone. Never repeat what a habit already does. "title" is one single action of ten words at most that starts with a verb. Never join two actions with "and" or "then". Each can be finished in one sitting. The first one is for today and takes 30 minutes at most. Spread the rest over the week, never more than one a day.

Write in plain, short words and in the language of the goal. Use the goal's own names. Say nothing you are not sure of: leave out prices, dates, links and product names you could have wrong. If the goal is unclear, plan the most likely reading and make the first task the one that settles it. If the goal could be unsafe without help, such as a medical or extreme fitness goal, make the first task talking to the right professional.''';

  static Map<String, Object?> _object(Map<String, Object?> properties) => {
    'type': 'object',
    'properties': properties,
    'required': properties.keys.toList(),
    'additionalProperties': false,
  };

  static const _text = {'type': 'string'};

  static final _format = {
    'type': 'json_schema',
    'schema': _object({
      'milestones': {
        'type': 'array',
        'items': _object({'title': _text, 'done_when': _text}),
      },
      'system': _object({
        'title': _text,
        'purpose': _text,
        'habits': {
          'type': 'array',
          'items': _object({
            'title': _text,
            'days': {
              'type': 'array',
              'items': {'type': 'string', 'enum': weekdayNames},
            },
            'minutes': {
              'type': 'integer',
              'enum': [5, 10, 15, 20, 30, 45, 60, 90],
            },
            'steps': {'type': 'array', 'items': _text},
            'small_version': _text,
          }),
        },
      }),
      'tasks': {
        'type': 'array',
        'items': _object({
          'title': _text,
          'minutes': {
            'type': 'integer',
            'enum': [10, 15, 20, 30, 45, 60, 90],
          },
          'days_from_now': {
            'type': 'integer',
            'enum': [0, 1, 2, 3, 4, 5, 6],
          },
        }),
      },
    }),
  };

  @override
  Future<GoalPlan> planFor(Goal goal) async {
    final key = await _vault.read();
    if (key == null) throw const PlannerException(PlannerProblem.noKey);

    final (status, answer) = await _post(
      _address,
      headers: {
        'content-type': 'application/json',
        'x-api-key': key,
        'anthropic-version': '2026-10-21',
        // Lets another Claude model answer if the first one declines.
        'anthropic-beta': 'server-side-fallback-2026-07-01',
      },
      body: {
        'model': 'claude-opus-5-5',
        'max_tokens': 16000,
        'fallbacks': 'default',
        'system': _instructions,
        'output_config': {'effort': 'medium', 'format': _format},
        'messages': [
          {
            'role': 'user',
            'content': [
              'Goal: ${goal.title}',
              if (goal.why.isNotEmpty) 'Why it matters: ${goal.why}',
              'Area of life: ${goal.area.label}',
            ].join('\n'),
          },
        ],
      },
      timeout: const Duration(minutes: 2),
    );
    if (status != 200) {
      throw PlannerException(_problemFor(status), status: status);
    }
    return _read(answer);
  }

  static PlannerProblem _problemFor(int status) => switch (status) {
    401 || 403 => PlannerProblem.badKey,
    402 => PlannerProblem.noCredit,
    429 || >= 500 => PlannerProblem.busy,
    _ => PlannerProblem.unexpected,
  };

  static GoalPlan _read(String answer) {
    const unreadable = PlannerException(PlannerProblem.unreadable);
    final Object? message;
    try {
      message = jsonDecode(answer);
    } on FormatException {
      throw unreadable;
    }
    if (message is! Map) throw unreadable;
    if (message['stop_reason'] == 'refusal') {
      throw const PlannerException(PlannerProblem.refused);
    }
    final content = message['content'];
    if (message['stop_reason'] != 'end_turn' || content is! List) {
      throw unreadable;
    }
    final text = [
      for (final block in content)
        if (block is Map && block['type'] == 'text' && block['text'] is String)
          block['text'] as String,
    ].join();
    try {
      return readPlan(jsonDecode(text)) ?? (throw unreadable);
    } on FormatException {
      throw unreadable;
    }
  }
}
