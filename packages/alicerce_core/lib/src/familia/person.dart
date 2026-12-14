/// Alguém da família: titular (adulto que cuida das finanças) ou dependente.
final class Person {
  const Person({required this.id, required this.name, required this.kind});

  final String id;
  final String name;
  final PersonKind kind;

  bool get isHolder => kind == PersonKind.holder;
}

enum PersonKind { holder, dependent }
