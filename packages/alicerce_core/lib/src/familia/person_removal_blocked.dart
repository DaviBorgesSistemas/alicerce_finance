/// A pessoa não pode ser removida agora. A [message] está pronta para a tela.
sealed class PersonRemovalBlocked implements Exception {
  const PersonRemovalBlocked(this.message);

  final String message;

  @override
  String toString() => message;
}

/// É o único titular: a família precisa de pelo menos um.
final class LastHolderCannotBeRemoved extends PersonRemovalBlocked {
  const LastHolderCannotBeRemoved()
    : super('A família precisa de pelo menos um titular.');
}

/// Contas, cartões, lançamentos, bens, apólices, necessidades de proteção ou
/// o simulador de aposentadoria ainda apontam para a pessoa; remover deixaria
/// esses registros sem dono. [usedIn] diz onde, em português ("contas",
/// "apólices").
final class PersonInUse extends PersonRemovalBlocked {
  PersonInUse(this.usedIn)
    : super(
        'Esta pessoa ainda aparece em ${usedIn.join(', ')}. '
        'Troque o titular por lá antes de remover.',
      );

  final List<String> usedIn;
}
