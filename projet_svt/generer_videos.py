"""
Fabrique les vidéos de toutes les séances (ou d'une liste) avec video_seance.py.
Les vidéos déjà faites sont ignorées : tu peux relancer le script sans rien refaire.

Prérequis (une seule fois) :  pip install edge-tts pillow imageio-ffmpeg
Utilisation (dans projet_svt/) :
  python generer_videos.py              -> toutes les séances SVT
  python generer_videos.py 1.1 1.2      -> seulement ces séances
  python generer_videos.py --python     -> les séances Python (P1.1, P2.1, ...)

Attention : une séance qui n'est pas encore dans cache_seances/ est d'abord
générée par Gemini (quota gratuit limité) puis transformée en vidéo.
"""
import json
import subprocess
import sys
from pathlib import Path


def ids_du_fichier(fichier: str):
    data = json.loads(Path(fichier).read_text(encoding="utf-8"))
    return [s["id"] for c in data["chapitres"] for s in c["seances"]]


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    if args:
        ids = args
    elif "--python" in sys.argv:
        ids = ids_du_fichier("seances_python.json")
    else:
        ids = ids_du_fichier("seances.json")

    Path("videos").mkdir(exist_ok=True)
    echecs = []
    for i, ident in enumerate(ids, 1):
        sortie = Path("videos") / f"seance_{ident}.mp4"
        if sortie.exists():
            print(f"[{i}/{len(ids)}] {ident} : déjà faite, je passe.")
            continue
        print(f"[{i}/{len(ids)}] {ident} : je fabrique la vidéo...")
        r = subprocess.run([sys.executable, "video_seance.py", ident])
        if r.returncode != 0:
            echecs.append(ident)
    print("\nTerminé.")
    if echecs:
        print("Échec pour :", ", ".join(echecs), "(relance le script pour réessayer)")


if __name__ == "__main__":
    main()
