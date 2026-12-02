/// Mode d'affichage des formulaires : « terrain » ou complet.
///
/// Le serveur marque chaque champ d'un formulaire avec `fieldwork` (case
/// « Terrain » de la config du champ). L'appli stocke et synchronise tous les
/// champs, mais n'affiche par défaut que les champs terrain. Un champ
/// obligatoire reste affiché même hors terrain, sinon la saisie serait
/// impossible.
///
/// Point d'extension : un futur réglage (ou la version bureau) n'a qu'à
/// passer [onlyFieldwork] à `false` pour tout afficher.
abstract final class FieldworkMode {
  static bool onlyFieldwork = true;
}
