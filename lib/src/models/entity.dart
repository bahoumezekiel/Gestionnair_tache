/// Contrats (interfaces pures) partagés par les entités du domaine.
library;

/// Contrat des objets porteurs d'un identifiant unique.
///
/// `abstract interface class` signifie que ce type ne peut être qu'implémenté
/// (`implements`), jamais étendu ni instancié.
abstract interface class Identifiable {
  /// Identifiant unique et immuable de l'entité.
  String get id;
}

/// Contrat des objets convertibles en structure JSON.
abstract interface class JsonSerializable {
  /// Retourne la représentation JSON de l'objet.
  Map<String, dynamic> toJson();
}

/// Contrat minimal exigé par les dépôts génériques.
///
/// Une entité est à la fois identifiable et sérialisable : ces deux capacités
/// suffisent au dépôt pour la retrouver et la persister.
abstract interface class Entity implements Identifiable, JsonSerializable {}
