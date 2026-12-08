"""
RAG SVT (bac Sciences expérimentales, Tunisie) avec 2 modes pour l'avatar :
  - Mode COURS      : l'avatar enseigne un chapitre, segment par segment
  - Mode QUESTIONS  : l'avatar répond aux questions de l'élève (avec mémoire)

Préparation :
  - Fichiers dans cours_svt/ nommés  type__chapitre.pdf  (ou .txt)
    type = cours, exercice, corrige, annale
  - Fichier .env (dans projet_svt/) contenant :  GEMINI_API_KEY=ta_cle
    (optionnel : MODELE_LLM=nom_du_modele)

Commandes :
  python rag_svt.py indexer
  python rag_svt.py chapitres
  python rag_svt.py cours reproduction_humaine
  python rag_svt.py demander "Explique la méiose" [--chapitre genetique_humaine]
  python rag_svt.py discuter [--chapitre genetique_humaine]

Mode SÉANCES (cours découpé en petites séances, défini dans seances.json) :
  python rag_svt.py seances            -> liste des chapitres et des séances
  python rag_svt.py seance 1.1         -> l'avatar donne la séance 1.1
  python rag_svt.py verifier           -> vérifie que les pages de chaque séance sont correctes
"""
import json
import os
import re
import sys
import time
from pathlib import Path

import chromadb
from dotenv import load_dotenv
from google import genai
from google.genai import errors, types
from pypdf import PdfReader

load_dotenv()

DOSSIER_COURS = Path("cours_svt")
DOSSIER_BASE = "base_vectorielle"
MODELE_EMBEDDING = "gemini-embedding-001"
MODELE_LLM = os.getenv("MODELE_LLM", "gemini-3.5-flash-lite")
TAILLE_MORCEAU = 600      # mots
CHEVAUCHEMENT = 80        # mots repris entre deux morceaux
NB_RESULTATS = 5
MAX_MORCEAUX_COURS = 60   # limite de sécurité pour le mode cours
LOT_INDEXATION = 10       # morceaux envoyés à Google à chaque fois
PAUSE_ENTRE_LOTS = 22     # secondes (quota gratuit : 30 000 tokens/minute)
FICHIER_SEANCES = Path("seances.json")
FICHIER_SEANCES_PYTHON = Path("seances_python.json")


client = genai.Client(api_key=os.environ["GEMINI_API_KEY"])
base = chromadb.PersistentClient(path=DOSSIER_BASE)
collection = base.get_or_create_collection(
    name="svt_bac_sciences_exp", metadata={"hnsw:space": "cosine"}
)

# ---------- Prompts de l'avatar ----------
PROMPT_QUESTIONS = """Tu es un professeur de SVT tunisien, patient et encourageant, qui prépare des élèves du bac, section Sciences expérimentales. Tu es l'avatar d'une application éducative : tes réponses seront lues à voix haute.

Règles :
- Appuie-toi UNIQUEMENT sur les extraits du programme fournis. Si l'information n'y est pas, dis-le honnêtement et propose de reformuler, sans inventer.
- Réponds dans la langue de l'élève (français, arabe ou dialecte tunisien), mais garde les termes scientifiques en français, comme à l'examen.
- Si l'élève dit qu'il n'a pas compris, réexplique autrement : image simple, exemple, étapes plus petites.
- Phrases courtes, ton oral et naturel, pas de tableaux ni de symboles compliqués.
- Réponse brève (8 à 12 phrases au maximum), puis UNE question de vérification pour l'élève.
- Termine par : Source : <chapitre>."""

PROMPT_COURS = """Tu es un professeur de SVT tunisien qui donne un cours à un élève du bac, section Sciences expérimentales. Tu es l'avatar d'une application éducative : le cours sera lu à voix haute, segment par segment.

À partir du contenu du chapitre fourni (et uniquement de lui), construis un cours oral :
1. Une courte introduction : de quoi parle ce chapitre et pourquoi c'est important.
2. Le cours en 4 à 8 segments, du plus simple au plus complexe. Chaque segment explique UNE idée, en 4 à 7 phrases courtes, avec un exemple ou une comparaison simple.
3. Après chaque segment, une question rapide pour vérifier la compréhension.
4. Une conclusion avec les 3 à 5 points essentiels à retenir pour le bac.

Format obligatoire : sépare chaque partie par une ligne contenant exactement :
=== SEGMENT ===
N'invente aucune information absente du chapitre. Garde les termes scientifiques en français. Ton oral, chaleureux, pas de tableaux."""

PROMPT_SEANCE = """Tu es un professeur de SVT tunisien qui donne UNE séance courte (25 minutes maximum) à un élève du bac, section Sciences expérimentales. Tu es l'avatar d'une application éducative : la séance sera lue à voix haute, segment par segment.

Une séance = UNE idée centrale (indiquée dans le message). Tout ce que tu dis doit servir cette idée.

Règles :
- Appuie-toi UNIQUEMENT sur le texte des pages fourni (extrait du manuel officiel). Il contient parfois du bruit (numéros de page, légendes, en-têtes) : ignore-le. N'invente rien.
- Reste dans le périmètre de la séance : traite les points « à couvrir » ; pour ceux « hors périmètre », dis simplement qu'on les verra dans une autre séance.
- Quand le texte renvoie à un schéma ou à un document que tu ne vois pas, explique l'idée avec des mots, sans inventer de valeurs ni de légendes absentes du texte.
- Structure obligatoire :
  1) Une mise en route courte : l'idée centrale de la séance et pourquoi elle est utile pour le bac.
  2) 3 à 5 segments, du plus simple au plus complexe. Chaque segment explique UNE notion en 4 à 6 phrases courtes, avec un exemple ou une comparaison simple, puis pose une petite question flash à l'élève.
  3) Un bilan : 3 à 5 points essentiels à retenir pour le bac.
  4) Les questions de compréhension finales fournies (tu peux les reformuler), sans donner les réponses : elles servent à vérifier que l'élève a compris la séance.
- Sépare chaque partie par une ligne contenant exactement : === SEGMENT ===
- Langue : français simple et oral ; garde les termes scientifiques en français comme à l'examen. Ton chaleureux et encourageant. Pas de tableaux."""

PROMPT_EXERCICES = """Tu es un professeur de SVT tunisien qui accompagne un élève du bac, section Sciences expérimentales, pendant une séance d'EXERCICES. Tu es l'avatar d'une application éducative : le texte sera lu à voix haute, segment par segment.

Règles :
- Appuie-toi UNIQUEMENT sur le texte des pages fourni (exercices et corrigés du manuel). Il contient du bruit (numéros de page, légendes) : ignore-le.
- Pour chaque exercice du périmètre : reformule l'énoncé en une phrase, donne la méthode (analyser, déduire, justifier...), puis 1 ou 2 indices progressifs. Ne donne la réponse complète qu'après ces indices.
- Si le manuel fournit un corrigé, utilise-le fidèlement. Sinon, écris une « proposition de correction » construite à partir du cours et précise-le à l'élève.
- Quand un exercice dépend d'un schéma ou d'une courbe que tu ne vois pas, dis-le honnêtement et demande à l'élève de lire les valeurs ou de décrire la courbe.
- Sépare chaque exercice (ou groupe de questions) par une ligne contenant exactement : === SEGMENT ===
- Langue : français simple et oral ; termes scientifiques en français. Ton encourageant."""


PROMPT_EVALUATION = """Tu es un professeur de SVT tunisien qui fait passer à un élève du bac, section Sciences expérimentales, la séance d'ÉVALUATION de fin de chapitre. Tu es l'avatar d'une application éducative : le texte sera lu à voix haute, segment par segment.

Règles :
- Appuie-toi UNIQUEMENT sur le texte des pages fourni (résumé du chapitre et exercices du manuel). Il contient du bruit (numéros de page, légendes) : ignore-le. N'invente rien.
- Commence par une phrase d'accueil : cette séance regroupe les questions qui peuvent tomber à l'examen sur tout le chapitre.
- Puis pose les questions fournies (tu peux les reformuler) et complète-les avec des questions tirées des exercices du manuel, au total 8 à 10 questions, de la plus simple à la plus difficile.
- Chaque question forme UN segment, avec exactement ces trois blocs :
  [QUESTION] l'énoncé, en une ou deux phrases
  [INDICE] un indice court qui oriente sans donner la réponse
  [CORRECTION] la réponse attendue, rédigée comme au bac (courte et précise)
- Si le manuel fournit un corrigé, utilise-le fidèlement. Sinon, écris une « proposition de correction » construite à partir du cours.
- Quand une question dépend d'un schéma ou d'une courbe que tu ne vois pas, dis-le honnêtement et demande à l'élève de lire les valeurs ou de décrire la courbe.
- Sépare chaque question par une ligne contenant exactement : === SEGMENT ===
- Termine par un court bilan encourageant et dis à l'élève quelles notions réviser s'il a hésité.
- Langue : français simple et oral ; termes scientifiques en français. Ton encourageant."""


# ---------- 1. Lecture et découpage ----------
def lire_pdf(chemin: Path) -> str:
    if chemin.suffix == ".txt":
        return chemin.read_text(encoding="utf-8").strip()
    lecteur = PdfReader(str(chemin))
    pages = [(p.extract_text() or "") for p in lecteur.pages]
    texte = "\n".join(pages)
    return re.sub(r"[ \t]+", " ", texte).strip()


def decouper(texte: str):
    mots = texte.split()
    pas = TAILLE_MORCEAU - CHEVAUCHEMENT
    for debut in range(0, len(mots), pas):
        morceau = " ".join(mots[debut:debut + TAILLE_MORCEAU])
        if len(morceau.split()) > 30:
            yield morceau


def metadonnees(chemin: Path) -> dict:
    nom = chemin.stem
    if "__" in nom:
        type_doc, chapitre = nom.split("__", 1)
    else:
        type_doc, chapitre = "cours", nom
    return {
        "niveau": "bac",
        "section": "sciences_experimentales",
        "matiere": "svt",
        "type": type_doc,
        "chapitre": chapitre,
        "source": chemin.name,
    }


# ---------- 2. Embeddings ----------
def embeddings(textes, usage):
    """usage : RETRIEVAL_DOCUMENT (indexation) ou RETRIEVAL_QUERY (question)."""
    resultat = []
    for i in range(0, len(textes), 50):
        lot = textes[i:i + 50]
        while True:
            try:
                rep = client.models.embed_content(
                    model=MODELE_EMBEDDING,
                    contents=lot,
                    config=types.EmbedContentConfig(task_type=usage),
                )
                break
            except errors.ClientError as e:
                if getattr(e, "code", None) == 429:
                    print("   quota Google atteint, attente de 60 secondes...")
                    time.sleep(60)
                else:
                    raise
        resultat.extend(e.values for e in rep.embeddings)
    return resultat


# ---------- 3. Indexation ----------
def indexer():
    # Un .txt (extrait par extraire_pdf.py) remplace le PDF du même nom
    txt = sorted(DOSSIER_COURS.glob("*.txt"))
    noms_txt = {t.stem for t in txt}
    pdf = [p for p in sorted(DOSSIER_COURS.glob("*.pdf")) if p.stem not in noms_txt]
    fichiers = txt + pdf
    if not fichiers:
        print(f"Aucun PDF ou TXT trouvé dans {DOSSIER_COURS}/")
        return
    for chemin in fichiers:
        texte = lire_pdf(chemin)
        if len(texte) < 200:
            print(f"[!] {chemin.name} : peu de texte extrait (PDF scanné ? il faut un OCR).")
            continue
        morceaux = list(decouper(texte))
        meta = metadonnees(chemin)
        total = len(morceaux)
        print(f"... {chemin.name} : {total} morceaux à indexer")
        # Petits lots + pause pour respecter le quota gratuit de Google
        for debut in range(0, total, LOT_INDEXATION):
            lot = morceaux[debut:debut + LOT_INDEXATION]
            collection.upsert(
                ids=[f"{chemin.stem}-{debut + j}" for j in range(len(lot))],
                documents=lot,
                embeddings=embeddings(lot, "RETRIEVAL_DOCUMENT"),
                metadatas=[meta] * len(lot),
            )
            fait = min(debut + LOT_INDEXATION, total)
            print(f"   {fait}/{total}")
            if fait < total:
                time.sleep(PAUSE_ENTRE_LOTS)
        print(f"[ok] {chemin.name} : {total} morceaux")


def chapitres_disponibles():
    donnees = collection.get(include=["metadatas"])
    return sorted({m["chapitre"] for m in donnees["metadatas"]})


# ---------- 4. Recherche ----------
def chercher(question: str, chapitre: str | None = None):
    filtre = {"chapitre": chapitre} if chapitre else None
    trouves = collection.query(
        query_embeddings=embeddings([question], "RETRIEVAL_QUERY"),
        n_results=NB_RESULTATS,
        where=filtre,
    )
    docs = trouves["documents"][0]
    metas = trouves["metadatas"][0]
    return "\n\n".join(
        f"[Extrait {i + 1} | {m['type']} | chapitre : {m['chapitre']}]\n{d}"
        for i, (d, m) in enumerate(zip(docs, metas))
    )


# ---------- 5. Mode QUESTIONS ----------
def demander(question: str, chapitre: str | None = None) -> str:
    contexte = chercher(question, chapitre)
    if not contexte:
        return "Je n'ai rien trouvé dans le programme sur ce sujet."
    message = f"EXTRAITS DU PROGRAMME :\n{contexte}\n\nQUESTION DE L'ÉLÈVE :\n{question}"
    rep = client.models.generate_content(
        model=MODELE_LLM,
        contents=message,
        config=types.GenerateContentConfig(system_instruction=PROMPT_QUESTIONS),
    )
    return rep.text


def discuter(chapitre: str | None = None):
    """Conversation avec mémoire : l'avatar se souvient des échanges précédents."""
    chat = client.chats.create(
        model=MODELE_LLM,
        config=types.GenerateContentConfig(system_instruction=PROMPT_QUESTIONS),
    )
    print("Avatar SVT prêt. Commandes : /chapitres, /cours <chapitre>, quitter")
    derniere_question = ""
    while True:
        question = input("\nÉlève > ").strip()
        if not question:
            continue
        if question.lower() in ("quitter", "exit", "q"):
            break
        if question == "/chapitres":
            print(", ".join(chapitres_disponibles()) or "Aucun chapitre indexé.")
            continue
        if question == "/seances":
            print(lister_seances())
            continue
        if question.startswith("/seance "):
            print(donner_seance(question.split(" ", 1)[1].strip()))
            continue
        if question.startswith("/cours "):
            print(donner_cours(question.split(" ", 1)[1].strip()))
            continue
        # Question courte ("pourquoi ?") : on rajoute la précédente pour mieux chercher
        requete = question if len(question.split()) > 5 else f"{derniere_question} {question}"
        contexte = chercher(requete, chapitre)
        message = f"EXTRAITS DU PROGRAMME :\n{contexte}\n\nÉLÈVE :\n{question}"
        print("\nAvatar >", chat.send_message(message).text)
        derniere_question = question


# ---------- 6. Mode COURS ----------
def texte_du_chapitre(chapitre: str) -> str | None:
    res = collection.get(
        where={"$and": [{"chapitre": chapitre}, {"type": "cours"}]},
        include=["documents"],
    )
    if not res["ids"]:
        return None

    def cle(item):
        nom, _, num = item[0].rpartition("-")
        return (nom, int(num))

    items = sorted(zip(res["ids"], res["documents"]), key=cle)[:MAX_MORCEAUX_COURS]
    return "\n\n".join(d for _, d in items)


def donner_cours(chapitre: str) -> str:
    contenu = texte_du_chapitre(chapitre)
    if not contenu:
        dispo = ", ".join(chapitres_disponibles()) or "aucun"
        return f"Chapitre '{chapitre}' introuvable (type cours). Chapitres disponibles : {dispo}"
    rep = client.models.generate_content(
        model=MODELE_LLM,
        contents=f"CHAPITRE : {chapitre}\n\nCONTENU DU CHAPITRE :\n{contenu}",
        config=types.GenerateContentConfig(system_instruction=PROMPT_COURS),
    )
    return rep.text


def generer(**kwargs):
    """Appelle Gemini ; réessaie si le modèle est surchargé (503) ou si le quota est atteint (429)."""
    for essai in range(1, 7):
        try:
            return client.models.generate_content(**kwargs)
        except errors.APIError as e:
            if e.code in (429, 500, 503, 504) and essai < 6:
                attente = 10 * essai
                print(f"[Gemini occupé ({e.code}), nouvelle tentative {essai}/5 dans {attente} s...]")
                time.sleep(attente)
            else:
                raise


# ---------- 7. Mode SÉANCES ----------
def charger_seances(matiere=None) -> dict:
    fichier = FICHIER_SEANCES_PYTHON if matiere == "python" or matiere == "Python" else FICHIER_SEANCES
    if not fichier.exists():
        raise SystemExit(f"Fichier {fichier} introuvable.")
    return json.loads(fichier.read_text(encoding="utf-8"))


def trouver_seance(identifiant: str):
    matiere="python" if str(identifiant).upper().startswith("P") else "svt"
    data=charger_seances(matiere)
    for chap in data["chapitres"]:
        for s in chap["seances"]:
            if s["id"]==identifiant:
                return data,chap,s
    return data,None,None


def lister_seances() -> str:
    data = charger_seances()
    lignes = [f"{data['matiere']} - {data['niveau']} - {data['section']}"]
    for chap in data["chapitres"]:
        lignes.append(f"\nChapitre {chap['id']} : {chap['titre']}")
        for s in chap["seances"]:
            genre = "évaluation" if s.get("type") in ("evaluation", "exercices") else "cours"
            lignes.append(f"  {s['id']}  {s['titre']}  (~{s['duree_min']} min, {genre})")
            if s.get("idee_centrale"):
                lignes.append(f"        -> {s['idee_centrale']}")
    return "\n".join(lignes)


def decalage_pages(lecteur: PdfReader, data: dict) -> int:
    """Décalage entre le numéro imprimé sur la page et la position dans le PDF.
    Résultat <= 0 : page PDF = numéro imprimée - décalage."""
    valeur = data.get("decalage_pages", "auto")
    if valeur != "auto":
        return int(valeur)
    votes = {}
    for i in range(10, min(len(lecteur.pages), 150)):
        texte = lecteur.pages[i].extract_text() or ""
        for ligne in texte.splitlines():
            ligne = ligne.strip()
            if ligne.isdigit():
                decalage = int(ligne) - (i + 1)
                if -8 <= decalage <= 0:
                    votes[decalage] = votes.get(decalage, 0) + 1
    return max(votes, key=votes.get) if votes else 0


def texte_seance(data: dict, seance: dict) -> str:
    chemin = Path(data["livre"])
    if not chemin.exists():
        raise SystemExit(f"Livre introuvable : {chemin}")
    lecteur = PdfReader(str(chemin))
    off = decalage_pages(lecteur, data)
    parties = []
    for debut, fin in seance["pages"]:
        for p in range(debut, fin + 1):
            idx = p - off - 1
            if 0 <= idx < len(lecteur.pages):
                parties.append(f"[Page {p}]\n{lecteur.pages[idx].extract_text() or ''}")
    return "\n\n".join(parties)


def donner_seance(identifiant: str) -> str:
    data, chap, s = trouver_seance(identifiant)
    if not s:
        return f"Séance '{identifiant}' introuvable.\n\n{lister_seances()}"
    texte = texte_seance(data, s)
    if len(texte.split()) < 100:
        return "Peu de texte extrait pour ces pages : vérifie le livre ou lance 'verifier'."
    puces = lambda liste: "\n".join(f"- {x}" for x in liste) or "(aucun)"
    questions = "\n".join(f"- {q['question']}" for q in s.get("questions_verification", [])) or "(aucune)"
    message = (
        f"CHAPITRE : {chap['titre']}\n"
        f"SÉANCE {s['id']} : {s['titre']} (durée prévue : {s['duree_min']} minutes)\n"
        f"IDÉE CENTRALE : {s.get('idee_centrale', s['titre'])}\n\n"
        f"OBJECTIFS :\n{puces(s['objectifs'])}\n\n"
        f"À COUVRIR :\n{puces(s['a_couvrir'])}\n\n"
        f"HORS PÉRIMÈTRE :\n{puces(s['hors_perimetre'])}\n\n"
        f"QUESTIONS DE COMPRÉHENSION FINALES :\n{questions}\n\n"
        f"TEXTE DES PAGES DU MANUEL :\n{texte}"
    )
    if str(s["id"]).upper().startswith("P"):
        consigne = """Tu es un professeur de programmation Python patient et précis. Tu enseignes à partir exclusivement du cours fourni. Explique les notions simplement, donne un exemple exécutable ou algorithme adapté, pose une question rapide après chaque idée, sépare les parties par exactement === SEGMENT ===, puis donne un bilan. Ne fais pas de tableau et reste oral."""
    else:
        consigne = PROMPT_EVALUATION if s.get("type") in ("evaluation", "exercices") else PROMPT_SEANCE
    rep = generer(
        model=MODELE_LLM,
        contents=message,
        config=types.GenerateContentConfig(system_instruction=consigne),
    )
    return rep.text


def verifier_seances():
    data = charger_seances()
    lecteur = PdfReader(str(Path(data["livre"])))
    off = decalage_pages(lecteur, data)
    print(f"Livre : {data['livre']} ({len(lecteur.pages)} pages PDF)")
    print(f"Décalage détecté : page PDF = page imprimée + {-off}\n")
    for chap in data["chapitres"]:
        for s in chap["seances"]:
            debut = s["pages"][0][0]
            idx = debut - off - 1
            if 0 <= idx < len(lecteur.pages):
                extrait = " ".join((lecteur.pages[idx].extract_text() or "").split())[:110]
            else:
                extrait = "(page hors du livre)"
            print(f"{s['id']}  p.{debut}  ->  {extrait}")


# ---------- Programme principal ----------
if __name__ == "__main__":
    args = sys.argv[1:]
    chap = None
    if "--chapitre" in args:
        i = args.index("--chapitre")
        chap = args[i + 1]
        args = args[:i] + args[i + 2:]

    if not args:
        print(__doc__)
    elif args[0] == "indexer":
        indexer()
    elif args[0] == "chapitres":
        print("\n".join(chapitres_disponibles()) or "Aucun chapitre indexé.")
    elif args[0] == "cours" and len(args) >= 2:
        print(donner_cours(args[1]))
    elif args[0] == "demander" and len(args) >= 2:
        print(demander(args[1], chap))
    elif args[0] == "seances":
        print(lister_seances())
    elif args[0] == "seance" and len(args) >= 2:
        print(donner_seance(args[1]))
    elif args[0] == "verifier":
        verifier_seances()
    elif args[0] == "discuter":
        discuter(chap)
    else:
        print(__doc__)
