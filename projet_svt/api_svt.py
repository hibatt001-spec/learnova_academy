"""
Petit serveur API pour l'application (Android / frontend).
La clé Gemini reste ici, sur le serveur : l'application ne la voit jamais.

Installation (une seule fois) :   pip install fastapi uvicorn
Lancement (dans projet_svt/) :    uvicorn api_svt:app --reload --port 8000
Test dans le navigateur :         http://127.0.0.1:8000/docs

Routes :
  GET  /catalogue          -> chapitres et séances (titre, idée centrale, durée, type)
  GET  /seance/{id}        -> la séance découpée en segments (mise en cache sur disque)
  POST /aide               -> réponse du chat d'aide : {"seance": "1.2", "question": "...", "historique": []}
  GET  /video/{id}         -> vidéo mp4 de la séance (créée avant avec video_seance.py / generer_videos.py)

Ce fichier utilise rag_svt.py et aide_seance.py sans les modifier.
"""
import json
import re
from pathlib import Path

from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import FileResponse
from pydantic import BaseModel
from fastapi.staticfiles import StaticFiles

import rag_svt as base
import aide_seance

DOSSIER_CACHE = Path("cache_seances")
DOSSIER_CACHE.mkdir(exist_ok=True)
DOSSIER_VIDEOS = Path("videos")

app = FastAPI(title="API SVT")
app.add_middleware(CORSMiddleware, allow_origins=["*"], allow_methods=["*"], allow_headers=["*"])


@app.get("/catalogue")
def catalogue(matiere: str | None = None):
    data = base.charger_seances(matiere)
    return {
        "matiere": data["matiere"],
        "niveau": data["niveau"],
        "section": data["section"],
        "chapitres": [
            {
                "id": c["id"],
                "titre": c["titre"],
                "seances": [
                    {k: s.get(k) for k in ("id", "titre", "idee_centrale", "duree_min", "type")}
                    for s in c["seances"]
                ],
            }
            for c in data["chapitres"]
        ],
    }


@app.get("/seance/{identifiant}")
def seance(identifiant: str, regenerer: bool = False):
    data, chap, s = base.trouver_seance(identifiant)
    if not s:
        raise HTTPException(404, f"Séance {identifiant} introuvable")
    fichier = DOSSIER_CACHE / f"{identifiant}.json"
    if fichier.exists() and not regenerer:
        return json.loads(fichier.read_text(encoding="utf-8"))
    try:
        texte = base.donner_seance(identifiant)
    except Exception as e:
        raise HTTPException(503, f"Génération impossible pour le moment : {e}")
    segments = [x.strip() for x in texte.split("=== SEGMENT ===") if x.strip()]
    resultat = {
        "id": s["id"],
        "titre": s["titre"],
        "idee_centrale": s.get("idee_centrale"),
        "type": s.get("type"),
        "duree_min": s.get("duree_min"),
        "segments": segments,
    }
    fichier.write_text(json.dumps(resultat, ensure_ascii=False, indent=2), encoding="utf-8")
    return resultat


class QuestionAide(BaseModel):
    seance: str
    question: str
    historique: list[dict] = []


@app.post("/aide")
def aide(q: QuestionAide):
    try:
        return {"reponse": aide_seance.aider(q.seance, q.question, q.historique)}
    except Exception as e:
        raise HTTPException(503, f"Aide indisponible pour le moment : {e}")


@app.get("/video/{identifiant}")
def video(identifiant: str):
    # On n'accepte que lettres, chiffres et points (pas de "../" vers d'autres dossiers).
    if not re.fullmatch(r"[A-Za-z0-9.]+", identifiant) or ".." in identifiant:
        raise HTTPException(400, "Identifiant invalide")
    fichier = DOSSIER_VIDEOS / f"seance_{identifiant}.mp4"
    if not fichier.is_file():
        raise HTTPException(404, f"Vidéo de la séance {identifiant} pas encore générée")
    return FileResponse(fichier, media_type="video/mp4")


# Page web de l'avatar : http://127.0.0.1:8000/app/
app.mount("/app", StaticFiles(directory="web", html=True), name="web")
