/// Met un numéro saisi au format international attendu par Firebase et par
/// l'envoi de SMS, ex. « 98 123 412 » devient « +21698123412 ».
///
/// Renvoie null si le numéro n'est pas utilisable.
/// - 8 chiffres : numéro tunisien, on ajoute +216
/// - commence par + ou 00 : numéro international, gardé tel quel
String? normaliserTelephone(String saisie) {
  var n = saisie.replaceAll(RegExp(r'[\s.\-()]'), '');
  if (n.startsWith('00')) n = '+${n.substring(2)}';

  if (RegExp(r'^\d{8}$').hasMatch(n)) return '+216$n';
  if (RegExp(r'^216\d{8}$').hasMatch(n)) return '+$n';
  // Un numéro tunisien a exactement 8 chiffres après l'indicatif.
  if (n.startsWith('+216')) return RegExp(r'^\+216\d{8}$').hasMatch(n) ? n : null;
  if (RegExp(r'^\+[1-9]\d{7,14}$').hasMatch(n)) return n;
  return null;
}
