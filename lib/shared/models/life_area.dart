/// The eight parts of life AshuOS helps develop.
enum LifeArea {
  physical('Physical'),
  intellect('Intellect'),
  discipline('Discipline'),
  expression('Expression'),
  creativity('Creativity'),
  exploration('Exploration'),
  career('Career and craft'),
  financial('Financial literacy');

  const LifeArea(this.label);

  final String label;
}
