import 'package:material_ui/material_ui.dart';

import '../../models/message_chat.dart';
import '../../services/chat_service.dart';
import '../../services/session_courante.dart';
import '../../theme.dart';
import '../../widgets/etat_erreur.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.besoinId, this.monId});

  final String besoinId;

  /// Injectable dans les tests ; sinon la personne connectée (demandeur ou intervenant).
  final String? monId;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _service = ChatService();
  late final String _monId = widget.monId ?? SessionCourante.instance.uid ?? '';
  final _champ = TextEditingController();
  bool _envoiEnCours = false;

  @override
  void dispose() {
    _champ.dispose();
    super.dispose();
  }

  Future<void> _envoyer() async {
    final texte = _champ.text.trim();
    if (texte.isEmpty || _envoiEnCours) return;
    setState(() => _envoiEnCours = true);
    try {
      await _service.envoyer(widget.besoinId, _monId, texte);
      _champ.clear();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Message non envoyé. ${messageErreur(e)}')));
      }
    } finally {
      if (mounted) setState(() => _envoiEnCours = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Chat')),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<List<MessageChat>>(
              stream: _service.messages(widget.besoinId),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return EtatErreur(snapshot.error);
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final messages = snapshot.data!;
                if (messages.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text('Aucun message. Écrivez le premier !',
                          textAlign: TextAlign.center),
                    ),
                  );
                }
                return ListView.separated(
                  reverse: true,
                  padding: const EdgeInsets.all(16),
                  itemCount: messages.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, i) => _Bulle(
                    message: messages[i],
                    estMoi: messages[i].expediteurId == _monId,
                  ),
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _champ,
                      minLines: 1,
                      maxLines: 4,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(labelText: 'Votre message'),
                      onSubmitted: (_) => _envoyer(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    onPressed: _envoiEnCours ? null : _envoyer,
                    style: FilledButton.styleFrom(backgroundColor: SanadCouleurs.violet),
                    icon: const Icon(Icons.send),
                    label: const Text('Envoyer'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Bulle extends StatelessWidget {
  const _Bulle({required this.message, required this.estMoi});

  final MessageChat message;
  final bool estMoi;

  @override
  Widget build(BuildContext context) {
    final heure = message.dateEnvoi;
    final texteHeure = heure == null
        ? ''
        : '${heure.hour.toString().padLeft(2, '0')}:${heure.minute.toString().padLeft(2, '0')}';

    return Align(
      alignment: estMoi ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.78),
        child: Semantics(
          label: '${estMoi ? 'Vous' : 'Votre interlocuteur'} : ${message.contenu}. $texteHeure',
          excludeSemantics: true,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: estMoi ? SanadCouleurs.violet : SanadCouleurs.blanc,
              borderRadius: SanadMesures.bordure,
              border: Border.fromBorderSide(SanadMesures.cote),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(message.contenu, style: Theme.of(context).textTheme.bodyLarge),
                if (texteHeure.isNotEmpty)
                  Text(texteHeure, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
