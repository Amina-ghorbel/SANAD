import 'package:flutter_test/flutter_test.dart';
import 'package:sanad_application/models/utilisateur.dart';
import 'package:sanad_application/services/session_courante.dart';

/// Protection des pages : qui a le droit d'aller où.
void main() {
  String? aller(String adresse, {bool pret = true, bool connecte = true, Role? role}) =>
      SessionCourante.redirection(pret: pret, connecte: connecte, role: role, adresse: adresse);

  test('une personne non connectée est renvoyée vers la connexion', () {
    expect(aller('/accueil', connecte: false), '/connexion');
    expect(aller('/patients', connecte: false), '/connexion');
    expect(aller('/connexion', connecte: false), isNull);
  });

  test('pendant le chargement, on ne quitte pas la page de connexion', () {
    expect(aller('/connexion', pret: false, connecte: false), isNull);
    expect(aller('/accueil', pret: false, connecte: false), '/connexion');
  });

  test('connecté sans profil : choix du profil', () {
    expect(aller('/accueil'), '/code');
    expect(aller('/code'), isNull);
  });

  test('chaque rôle reste dans ses pages', () {
    expect(aller('/accueil', role: Role.personne), isNull);
    expect(aller('/demandes/abc/chat', role: Role.personne), isNull);
    expect(aller('/urgence', role: Role.personne), isNull);
    expect(aller('/patients', role: Role.personne), '/accueil');

    expect(aller('/besoins/abc', role: Role.intervenant), isNull);
    expect(aller('/missions/abc/chat', role: Role.intervenant), isNull);
    expect(aller('/sante', role: Role.intervenant), '/besoins');
    expect(aller('/urgence', role: Role.intervenant), '/besoins');

    expect(aller('/patients/xyz', role: Role.professionnel), isNull);
    expect(aller('/demandes', role: Role.professionnel), '/patients');
  });

  test('une personne connectée ne revient pas sur la connexion', () {
    expect(aller('/connexion', role: Role.intervenant), '/besoins');
  });

  test('« /profil » n\'ouvre pas « /profilXYZ » par erreur', () {
    expect(SessionCourante.autorise(Role.personne, '/profil'), isTrue);
    expect(SessionCourante.autorise(Role.personne, '/profilXYZ'), isFalse);
  });
}
