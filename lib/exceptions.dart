// ============================================================================
// exceptions.dart
//
// Ce fichier définit les "exceptions personnalisées" de l'application.
// En Dart, une exception est simplement une classe qui "implémente"
// (implements) la classe Exception. Cela permet de créer des erreurs
// avec un sens précis pour NOTRE application, plutôt que d'utiliser des
// erreurs génériques.
//
// Avantage : dans le code, on peut écrire
//   try {
//     ...
//   } on TacheNonTrouveeException catch (e) {
//     print('Erreur : $e');
//   }
// et savoir exactement quel type de problème est survenu.
// ============================================================================

/// Exception levée lorsqu'on essaie d'agir sur une tâche
/// (la supprimer, la terminer, ...) qui n'existe pas dans le dépôt.
class TacheNonTrouveeException implements Exception {
  final String message;

  TacheNonTrouveeException(this.message);

  // toString() est appelée automatiquement quand on fait print(exception)
  // ou quand on écrit '$exception' dans une chaîne de caractères.
  @override
  String toString() => message;
}

/// Exception levée lorsque des données fournies par l'utilisateur
/// (ou lues depuis le fichier JSON) sont invalides : titre vide,
/// priorité inconnue, date mal formée, etc.
class DonneesInvalidesException implements Exception {
  final String message;

  DonneesInvalidesException(this.message);

  @override
  String toString() => message;
}
