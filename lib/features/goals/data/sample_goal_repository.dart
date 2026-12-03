import '../../../shared/models/life_area.dart';
import '../domain/goal.dart';

/// Invented content, so the design can be judged before real data exists.
class SampleGoalRepository implements GoalRepository {
  const SampleGoalRepository(this.today);

  final DateTime today;

  @override
  Future<List<Goal>> all() async => [
    Goal(
      id: 'read',
      title: 'Read 12 geopolitics books',
      why: 'Become a knowledgeable and articulate person',
      area: LifeArea.intellect,
      targetDate: DateTime(today.year, today.month + 6),
      milestones: const [
        Milestone(
          title: 'Choose the twelve books',
          doneWhen: 'All twelve titles are written down',
          isDone: true,
        ),
        Milestone(
          title: 'Read the first four',
          doneWhen: 'Four books finished, one page of notes each',
          isDone: true,
        ),
        Milestone(
          title: 'Read the next four',
          doneWhen: 'Eight books finished',
        ),
        Milestone(title: 'Read the last four', doneWhen: 'All twelve finished'),
      ],
    ),
    Goal(
      id: 'cloud',
      title: 'Build a small cloud project',
      why: 'Build a career I am proud of',
      area: LifeArea.career,
      targetDate: DateTime(today.year, today.month + 3),
      milestones: const [
        Milestone(
          title: 'Learn the basics',
          doneWhen: 'Can explain storage, access and cost to a friend',
          isDone: true,
        ),
        Milestone(
          title: 'Put one page online',
          doneWhen: 'The page opens from another phone',
        ),
        Milestone(
          title: 'Write down what was learned',
          doneWhen: 'One page of notes',
        ),
      ],
    ),
    const Goal(
      id: 'swim',
      title: 'Swim 2 km without stopping',
      why: 'Become strong and athletic',
      area: LifeArea.physical,
      milestones: [
        Milestone(
          title: 'Swim 500 m',
          doneWhen: '500 m without a rest',
          isDone: true,
        ),
        Milestone(
          title: 'Swim 1 km',
          doneWhen: '1 km without a rest',
          isDone: true,
        ),
        Milestone(title: 'Swim 1.5 km', doneWhen: '1.5 km without a rest'),
        Milestone(title: 'Swim 2 km', doneWhen: '2 km without a rest'),
      ],
    ),
    const Goal(
      id: 'trek',
      title: 'Walk a three-day trek',
      why: 'Explore places I have never been',
      area: LifeArea.exploration,
      milestones: [],
    ),
  ];
}
