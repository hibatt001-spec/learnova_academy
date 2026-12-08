import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../core/config/app_config.dart';
import '../../core/theme/colors.dart';
import '../../models/ui.dart';

class _Msg {
  final bool me;
  final String text;
  const _Msg(this.me, this.text);
}

class LiyoView extends StatefulWidget {
  final bool showHeader;

  /// Identifiant de la séance du serveur (ex: "1.2") dont Liyo s'aide pour
  /// répondre. Par défaut : AppConfig.defaultSeance.
  final String? seanceId;
  const LiyoView({super.key, this.showHeader = true, this.seanceId});

  @override
  State<LiyoView> createState() => _LiyoViewState();
}

class _LiyoViewState extends State<LiyoView> {
  static const _welcome = _Msg(
      false,
      'Bonjour ! Je suis Liyo, ton professeur virtuel. '
      "Quel sujet souhaites-tu comprendre aujourd'hui ?");

  static const _suggestions = [
    'Explique-moi la méiose',
    "Je n'ai pas compris",
    'Donne un exemple',
  ];

  static final Uri _aideUri = Uri.parse(AppConfig.aideUrl);

  final _ctrl = TextEditingController();
  final _scroll = ScrollController();
  // Un seul client HTTP réutilisé: la connexion reste ouverte => plus rapide.
  final _client = http.Client();
  final List<_Msg> _msgs = [_welcome];
  bool _typing = false;

  @override
  void dispose() {
    _ctrl.dispose();
    _scroll.dispose();
    _client.close();
    super.dispose();
  }

  void _scrollDown() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut);
      }
    });
  }

  Future<String> _askLiyo(String question) async {
    // Historique = les derniers messages (sans la question en cours ni le
    // message d'accueil, qui n'est pas une vraie réponse du serveur).
    final past = _msgs.sublist(1, _msgs.length - 1);
    final recent = past.length > AppConfig.maxHistory
        ? past.sublist(past.length - AppConfig.maxHistory)
        : past;
    // Le serveur (Gemini) veut une alternance user/model qui commence par
    // "user" : on retire les messages de Liyo en tête après la coupe.
    var start = 0;
    while (start < recent.length && !recent[start].me) {
      start++;
    }
    final history = [
      for (final m in recent.sublist(start))
        {'role': m.me ? 'user' : 'model', 'text': m.text},
    ];

    // Jeton Firebase : pas encore vérifié par le serveur projet_svt, mais
    // prêt pour quand il refusera les appels de personnes non connectées.
    final token = await FirebaseAuth.instance.currentUser?.getIdToken();

    final response = await _client
        .post(
          _aideUri,
          headers: {
            'Content-Type': 'application/json',
            if (token != null) 'Authorization': 'Bearer $token',
          },
          body: jsonEncode({
            'seance': widget.seanceId ?? AppConfig.defaultSeance,
            'question': question,
            'historique': history,
          }),
        )
        .timeout(AppConfig.requestTimeout);

    if (response.statusCode != 200) {
      throw Exception('Erreur serveur : ${response.statusCode}');
    }

    // utf8.decode(bodyBytes): évite les accents cassés si le serveur
    // n'envoie pas "charset=utf-8".
    final data = jsonDecode(utf8.decode(response.bodyBytes));
    return (data is Map ? data['reponse']?.toString() : null) ??
        'Désolé, je n’ai pas pu générer une réponse.';
  }

  Future<void> _send(String text) async {
    final t = text.trim();
    if (t.isEmpty || _typing) return;

    setState(() {
      _msgs.add(_Msg(true, t));
      _typing = true;
    });
    _ctrl.clear();
    _scrollDown();

    String answer;
    try {
      answer = await _askLiyo(t);
    } on TimeoutException {
      answer = 'Le serveur met trop de temps à répondre. Réessaie dans un instant.';
    } catch (e) {
      debugPrint('Liyo API Error: $e');
      answer = 'Désolé, une erreur est survenue. '
          'Vérifie ta connexion et réessaie.';
    }

    if (!mounted) return;
    setState(() {
      _msgs.add(_Msg(false, answer));
      _typing = false;
    });
    _scrollDown();
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: kCream,
      child: SafeArea(
        bottom: false,
        child: Column(children: [
          if (widget.showHeader)
            const ScreenHeader(
                title: 'Liyo AI',
                subtitle: 'Ton assistant intelligent',
                bell: false),
          Expanded(
            child: ListView.builder(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
              itemCount: _msgs.length + (_typing ? 1 : 0),
              itemBuilder: (_, i) {
                if (i == _msgs.length) {
                  return const _Bubble(_Msg(false, 'Liyo écrit...'));
                }
                return _Bubble(_msgs[i]);
              },
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              scrollDirection: Axis.horizontal,
              itemCount: _suggestions.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) => ActionChip(
                label: Text(_suggestions[i]),
                backgroundColor: kSoft,
                labelStyle: const TextStyle(
                    color: kInk, fontWeight: FontWeight.w600, fontSize: 13),
                onPressed: () => _send(_suggestions[i]),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
            child: Row(children: [
              Expanded(
                child: SoftCard(
                  radius: 28,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TextField(
                    controller: _ctrl,
                    textInputAction: TextInputAction.send,
                    onSubmitted: _send,
                    decoration: InputDecoration(
                      hintText: 'Écrire un message...',
                      border: InputBorder.none,
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.mic_rounded, color: kPrimary),
                        onPressed: () => ScaffoldMessenger.of(context)
                            .showSnackBar(const SnackBar(
                                content: Text('Micro bientôt disponible.'))),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Material(
                color: kInk,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => _send(_ctrl.text),
                  child: const Padding(
                    padding: EdgeInsets.all(14),
                    child: Icon(Icons.send_rounded, color: Colors.white),
                  ),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// Bulle de message (widget séparé: Flutter ne la reconstruit pas inutilement).
class _Bubble extends StatelessWidget {
  final _Msg msg;
  const _Bubble(this.msg);

  @override
  Widget build(BuildContext context) {
    final me = msg.me;
    return Align(
      alignment: me ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        constraints:
            BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.78),
        decoration: BoxDecoration(
          color: me ? kPrimary : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(me ? 18 : 4),
            bottomRight: Radius.circular(me ? 4 : 18),
          ),
          boxShadow: [
            BoxShadow(
                color: kPrimary.withAlpha(25),
                blurRadius: 10,
                offset: const Offset(0, 3)),
          ],
        ),
        child: Text(msg.text,
            style: TextStyle(
                height: 1.4, fontSize: 14, color: me ? Colors.white : kInk)),
      ),
    );
  }
}
