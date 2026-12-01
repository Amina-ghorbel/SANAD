import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

/// La personne connectée : seulement ce dont SANAD a besoin.
typedef Session = ({String uid, String telephone});

/// Erreur de connexion avec un message en français, prêt à être affiché.
class ErreurConnexion implements Exception {
  const ErreurConnexion(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Tout l'accès à Firebase Authentication (connexion par SMS) est ici.
///
/// Enchaînement :
///   1. envoyerCode()  -> verifyPhoneNumber : Firebase envoie le SMS
///   2. codeEnvoye     -> on reçoit un « verificationId »
///   3. validerCode()  -> verificationId + code tapé = signInWithCredential
class AuthService {
  AuthService({FirebaseAuth? auth}) : _authInjecte = auth;

  final FirebaseAuth? _authInjecte;

  // Lu seulement au moment de s'en servir : créer le service ne touche pas Firebase.
  FirebaseAuth get _auth => _authInjecte ?? FirebaseAuth.instance;

  /// null si personne n'est connecté. Firebase garde la session sur le
  /// téléphone : on reste connecté après la fermeture de l'application.
  Session? get session {
    if (_authInjecte == null && Firebase.apps.isEmpty) return null; // tests
    final u = _auth.currentUser;
    return u == null ? null : (uid: u.uid, telephone: u.phoneNumber ?? '');
  }

  /// Demande l'envoi du code. Firebase répond par l'un de ces rappels :
  ///  - [codeEnvoye]      : le SMS est parti, il faut saisir le code ;
  ///  - [connecte]        : Android a lu le SMS et connecté tout seul ;
  ///  - [echec]           : numéro refusé, pas de réseau, quota dépassé… ;
  ///  - [delaiDepasse]    : la lecture automatique a expiré, saisie manuelle.
  Future<void> envoyerCode({
    required String telephone,
    required void Function(String verificationId, int? jetonRenvoi) codeEnvoye,
    required void Function(Session session) connecte,
    required void Function(ErreurConnexion erreur) echec,
    required void Function(String verificationId) delaiDepasse,
    int? jetonRenvoi,
  }) async {
    try {
      await _auth.setLanguageCode('fr'); // SMS rédigé en français
      await _auth.verifyPhoneNumber(
        phoneNumber: telephone,
        timeout: const Duration(seconds: 60),
        forceResendingToken: jetonRenvoi, // pour « Renvoyer le code »
        verificationCompleted: (credential) async {
          try {
            connecte(await _connecter(credential));
          } on ErreurConnexion catch (e) {
            echec(e);
          }
        },
        verificationFailed: (e) => echec(_traduire(e)),
        codeSent: codeEnvoye,
        codeAutoRetrievalTimeout: delaiDepasse,
      );
    } on FirebaseAuthException catch (e) {
      echec(_traduire(e));
    } catch (_) {
      echec(const ErreurConnexion('Envoi du code impossible. Réessayez.'));
    }
  }

  /// Vérifie le code à 6 chiffres tapé par la personne.
  Future<Session> validerCode(String verificationId, String code) => _connecter(
        PhoneAuthProvider.credential(verificationId: verificationId, smsCode: code),
      );

  Future<Session> _connecter(PhoneAuthCredential credential) async {
    try {
      final resultat = await _auth.signInWithCredential(credential);
      final u = resultat.user!;
      return (uid: u.uid, telephone: u.phoneNumber ?? '');
    } on FirebaseAuthException catch (e) {
      throw _traduire(e);
    }
  }

  Future<void> deconnecter() => _auth.signOut();

  ErreurConnexion _traduire(FirebaseAuthException e) => ErreurConnexion(switch (e.code) {
        'invalid-phone-number' => 'Numéro de téléphone invalide.',
        'invalid-verification-code' => 'Code incorrect. Vérifiez le SMS.',
        'session-expired' || 'code-expired' => 'Code expiré. Demandez un nouveau code.',
        'too-many-requests' => 'Trop d\'essais. Réessayez plus tard.',
        'quota-exceeded' => 'Limite de SMS atteinte. Réessayez plus tard.',
        'network-request-failed' => 'Pas de connexion Internet.',
        'operation-not-allowed' =>
          'La connexion par SMS n\'est pas activée dans Firebase.',
        'billing-not-enabled' =>
          'Envoi de vrais SMS indisponible : utilisez un numéro de test Firebase.',
        _ => 'Connexion impossible (${e.code}).',
      });
}
