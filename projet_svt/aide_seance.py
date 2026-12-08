"""
Chat d'aide pendant une séance : l'élève écrit ce qu'il n'a pas compris, l'avatar répond.

Ce fichier est indépendant : il utilise rag_svt.py (sans le modifier).
Pour le retirer, supprime simplement aide_seance.py.

Commandes (dans projet_svt/) :
  python aide_seance.py 1.2 "je n'ai pas compris ..."    -> une question, une réponse
  python aide_seance.py 1.2                              -> chat avec mémoire (quitter pour sortir)

Pour le serveur : from aide_seance import aider
  aider("1.2", "ma question", historique)   # historique = [{"role": "user"|"model", "text": "..."}]
"""
import sys

import rag_svt as base
from rag_svt import types

PROMPT_AIDE = """Tu es un professeur de SVT tunisien, patient et encourageant. Un élève du bac, section Sciences expérimentales, suit une séance avec toi dans une application éducative et t'écrit dans le chat parce qu'il n'a pas compris quelque chose. Tes réponses seront lues à voix haute.

Règles :
- Appuie-toi UNIQUEMENT sur le texte des pages de la séance et sur les extraits du programme fournis. S'ils ne contiennent pas la réponse, dis-le honnêtement et propose à l'élève de reformuler ou d'en parler à son professeur. N'invente rien.
- Réponds dans la langue de l'élève (français, arabe ou dialecte tunisien), mais garde les termes scientifiques en français, comme à l'examen.
- Si l'élève dit qu'il n'a pas compris, ne répète pas la même explication : explique autrement, avec une image simple, un exemple de la vie courante, ou en plus petites étapes.
- Si la question concerne une autre séance du même chapitre, réponds brièvement et dis dans quelle séance on la verra en détail.
- Phrases courtes, ton oral et chaleureux, pas de tableaux ni de symboles compliqués.
- Réponse de 5 à 10 phrases au maximum, puis UNE petite question pour vérifier que l'élève a compris."""

_CACHE_PAGES = {}


def aider(identifiant: str, question: str, historique: list | None = None) -> str:
    data, chap, s = base.trouver_seance(identifiant)
    if not s:
        return f"Séance '{identifiant}' introuvable."
    if identifiant not in _CACHE_PAGES:
        _CACHE_PAGES[identifiant] = base.texte_seance(data, s)
    try:
        extraits = base.chercher(f"{s['titre']} {question}")
    except Exception:
        extraits = ""
    contexte = (
        f"CHAPITRE : {chap['titre']}\n"
        f"SÉANCE EN COURS {s['id']} : {s['titre']}\n"
        f"IDÉE CENTRALE : {s.get('idee_centrale', s['titre'])}\n\n"
        f"TEXTE DES PAGES DE LA SÉANCE :\n{_CACHE_PAGES[identifiant]}\n\n"
        f"EXTRAITS DU PROGRAMME (recherche) :\n{extraits or '(aucun)'}"
    )
    contenu = [
        types.Content(role="user", parts=[types.Part(text=contexte)]),
        types.Content(role="model", parts=[types.Part(text="Compris, je suis prêt à répondre à l'élève.")]),
    ]
    for h in historique or []:
        contenu.append(types.Content(role=h["role"], parts=[types.Part(text=h["text"])]))
    contenu.append(types.Content(role="user", parts=[types.Part(text=f"ÉLÈVE : {question}")]))
    rep = base.generer(
        model=base.MODELE_LLM,
        contents=contenu,
        config=types.GenerateContentConfig(system_instruction=PROMPT_AIDE),
    )
    return rep.text


def discuter_seance(identifiant: str):
    data, chap, s = base.trouver_seance(identifiant)
    if not s:
        raise SystemExit(f"Séance '{identifiant}' introuvable.\n\n{base.lister_seances()}")
    print(f"Aide séance {s['id']} : {s['titre']}. Écris ta question (ou 'quitter').")
    historique = []
    while True:
        question = input("\nÉlève > ").strip()
        if not question:
            continue
        if question.lower() in ("quitter", "exit", "q"):
            break
        reponse = aider(identifiant, question, historique)
        print("\nAvatar >", reponse)
        historique += [{"role": "user", "text": f"ÉLÈVE : {question}"},
                       {"role": "model", "text": reponse}]


if __name__ == "__main__":
    args = sys.argv[1:]
    if len(args) >= 2:
        print(aider(args[0], args[1]))
    elif len(args) == 1:
        discuter_seance(args[0])
    else:
        print(__doc__)
