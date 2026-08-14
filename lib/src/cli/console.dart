import 'dart:convert';
import 'dart:io';

/// Fine couche d'abstraction au-dessus de `stdin` / `stdout`.
///
/// Regrouper les entrées-sorties ici garde le reste de l'application testable :
/// aucune autre classe n'écrit directement dans la console.
class Console {
  /// Crée une console, avec ou sans couleurs ANSI.
  const Console({this.useColors = true});

  /// Active la colorisation ANSI de la sortie.
  final bool useColors;

  static const String _reset = '\u001b[0m';
  static const String _bold = '\u001b[1m';
  static const String _red = '\u001b[31m';
  static const String _green = '\u001b[32m';
  static const String _yellow = '\u001b[33m';
  static const String _cyan = '\u001b[36m';
  static const String _grey = '\u001b[90m';

  String _paint(String text, String color) =>
      useColors ? '$color$text$_reset' : text;

  /// Affiche un titre encadré.
  void title(String text) {
    final line = '=' * (text.length + 4);
    writeLine('');
    writeLine(_paint(line, _cyan));
    writeLine(_paint('  ${text.toUpperCase()}  ', '$_bold$_cyan'));
    writeLine(_paint(line, _cyan));
  }

  /// Affiche un message d'information.
  void info(String text) => writeLine(_paint(text, _cyan));

  /// Affiche un message de succès.
  void success(String text) => writeLine(_paint('[OK] $text', _green));

  /// Affiche un avertissement.
  void warning(String text) => writeLine(_paint('[!] $text', _yellow));

  /// Affiche une erreur sur la sortie d'erreur standard.
  void error(String text) => stderr.writeln(_paint('[ERREUR] $text', _red));

  /// Affiche un texte discret (aide, séparateurs).
  void hint(String text) => writeLine(_paint(text, _grey));

  /// Écrit une ligne brute sur la sortie standard.
  void writeLine([String text = '']) => stdout.writeln(text);

  /// Affiche une invite [prompt] puis lit une ligne saisie par l'utilisateur.
  ///
  /// Retourne `null` lorsque le flux d'entrée est fermé (Ctrl+D), ce qui permet
  /// à la boucle principale de se terminer proprement.
  String? ask(String prompt) {
    stdout.write('$prompt : ');
    return stdin.readLineSync(encoding: utf8)?.trim();
  }

  /// Lit une réponse par oui ou non ; [defaultValue] s'applique si la saisie
  /// est vide.
  bool confirm(String prompt, {bool defaultValue = false}) {
    final suffix = defaultValue ? '[O/n]' : '[o/N]';
    final answer = ask('$prompt $suffix')?.toLowerCase();
    if (answer == null || answer.isEmpty) {
      return defaultValue;
    }
    return answer == 'o' || answer == 'oui' || answer == 'y' || answer == 'yes';
  }
}
