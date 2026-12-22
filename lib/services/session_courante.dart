import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/utilisateur.dart';
import 'utilisateur_service.dart';

/// La personne connectée, partagée par toute l'application.
///
/// C'est la SEULE source de vérité sur « qui est connecté » et « avec quel
/// rôle » : le routeur s'en sert pour protéger les pages, et les écrans pour
/// lire l'identifiant (uid) à enregistrer dans Firestore.
///
/// Écoute :
///  - FirebaseAuth.authStateChanges() : connexion / déconnexion ;
///  - utilisateurs/{uid} en temps réel : rôle, nom, vérification.
class SessionCourante extends ChangeNotifier {
  SessionCourante._();

  static final instance = SessionCourante._();

  StreamSubscription<User?>? _abonnementAuth;
  StreamSubscription<Utilisateur?>? _abonnementProfil;

  String? _uid;
  Utilisateur? _profil;
  bool _pret = false;

  /// Identifiant Firebase de la personne connectée, ou null.
  String? get uid => _uid;

  /// Son profil (rôle, nom…), ou null s'il reste à compléter.
  Utilisateur? get profil => _profil;

  /// true dès que l'état de connexion et le profil sont connus.
  bool get pret => _pret;

  bool get connecte => _uid != null;

  /// Prénom pour l'affichage : premier mot du nom.
  String get prenom {
    final nom = _profil?.nom.trim() ?? '';
    return nom.isEmpty ? '' : nom.split(RegExp(r'\s+')).first;
  }

  /// Pour les écrans protégés : le routeur garantit qu'une personne est
  /// connectée avant de les afficher.
  String get uidObligatoire {
    final u = _uid;
    if (u == null) throw StateError('Aucune personne connectée.');
    return u;
  }

  /// À appeler une fois, après Firebase.initializeApp (dans main).
  void demarrer() {
    _abonnementAuth ??= FirebaseAuth.instance.authStateChanges().listen(_surAuth);
  }

  void _surAuth(User? utilisateur) {
    _abonnementProfil?.cancel();
    _abonnementProfil = null;
    _uid = utilisateur?.uid;
    _profil = null;
    if (utilisateur == null) {
      _pret = true;
      notifyListeners();
      return;
    }
    _pret = false;
    notifyListeners();
    _abonnementProfil = UtilisateurService().suivre(utilisateur.uid).listen(
      (profil) {
        _profil = profil;
        _pret = true;
        notifyListeners();
      },
      // Sans réseau ni cache : on considère l'état connu (profil à compléter
      // ou à recharger), pour ne jamais bloquer l'écran de chargement.
      onError: (Object _) {
        _pret = true;
        notifyListeners();
      },
    );
  }

  /// Pages accessibles à chaque rôle (préfixes d'adresse).
  static const _zones = {
    Role.personne: ['/accueil', '/demandes', '/sante', '/profil', '/urgence'],
    Role.intervenant: ['/besoins', '/missions', '/intervenant'],
    Role.professionnel: ['/patients', '/pro'],
  };

  static bool autorise(Role role, String adresse) => _zones[role]!
      .any((z) => adresse == z || adresse.startsWith('$z/'));

  /// Logique de redirection du routeur, testable sans Firebase.
  ///  - pas connecté            → /connexion ;
  ///  - connecté, sans profil   → /code (choix du profil) ;
  ///  - connecté, avec profil   → seulement les pages de SON rôle.
  static String? redirection({
    required bool pret,
    required bool connecte,
    required Role? role,
    required String adresse,
  }) {
    final pageConnexion = adresse == '/connexion' || adresse == '/code';
    if (!pret) return connecte || pageConnexion ? null : '/connexion';
    if (!connecte) return pageConnexion ? null : '/connexion';
    if (role == null) return adresse == '/code' ? null : '/code';
    if (pageConnexion || !autorise(role, adresse)) return role.accueil;
    return null;
  }
}
