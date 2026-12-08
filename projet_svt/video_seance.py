"""
Fabrique la vidéo d'UNE séance : salle de classe + tableau + avatar + voix + sous-titres.

Prérequis (une seule fois) :
  pip install edge-tts pillow
  pip install imageio-ffmpeg      (fournit ffmpeg sans rien installer dans Windows)
  (si ffmpeg est déjà installé sur ton PC, il sera utilisé en priorité)

Utilisation (dans projet_svt/) :
  python video_seance.py 1.1                 -> videos/seance_1.1.mp4
  python video_seance.py 1.1 --test          -> seulement les 3 premières scènes (essai rapide)
  python video_seance.py 1.1 --voix fr-FR-HenriNeural
  python video_seance.py 1.1 --avatar prof.png     (image de l'avatar, fond transparent de préférence)

Le texte vient de cache_seances/<id>.json (généré par generer_tout.py). S'il n'existe pas,
le script demande la séance à Gemini via rag_svt.py.
Ce fichier ne modifie aucun autre fichier. Il crée seulement le dossier videos/.
La voix est celle de Microsoft Edge (edge-tts) : gratuite, sans clé, mais il faut internet.
"""
import asyncio
import json
import re
import shutil
import subprocess
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

L, H = 1280, 720
DOSSIER_CACHE = Path("cache_seances")
DOSSIER_VIDEOS = Path("videos")
VOIX_PAR_DEFAUT = "fr-FR-DeniseNeural"
POLICES = [
    "C:/Windows/Fonts/arial.ttf", "C:/Windows/Fonts/segoeui.ttf",
    "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
    "/Library/Fonts/Arial.ttf",
]
POLICES_GRAS = [
    "C:/Windows/Fonts/arialbd.ttf", "C:/Windows/Fonts/segoeuib.ttf",
    "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
    "/Library/Fonts/Arial Bold.ttf",
]


def police(taille, gras=False):
    for chemin in (POLICES_GRAS if gras else POLICES):
        if Path(chemin).exists():
            return ImageFont.truetype(chemin, taille)
    return ImageFont.load_default()


# ---------- Texte ----------
def nettoyer(texte: str) -> str:
    texte = re.sub(r"[*_`#>]+", "", texte)
    texte = re.sub(r"^\s*[-•]\s+", "", texte, flags=re.M)
    texte = re.sub(r"\s*\n\s*", " ", texte)
    return re.sub(r"\s{2,}", " ", texte).strip()


def scenes_du_segment(texte: str, max_car: int = 210):
    """Découpe un segment en petites scènes (une ou deux phrases) pour les sous-titres."""
    phrases = re.split(r"(?<=[.!?…])\s+", nettoyer(texte))
    scenes, courant = [], ""
    for p in phrases:
        if courant and len(courant) + len(p) > max_car:
            scenes.append(courant)
            courant = p
        else:
            courant = f"{courant} {p}".strip()
    if courant:
        scenes.append(courant)
    return scenes


# ---------- Image ----------
def couper(draw, texte, fonte, largeur):
    lignes, ligne = [], ""
    for mot in texte.split():
        essai = f"{ligne} {mot}".strip()
        if draw.textlength(essai, font=fonte) <= largeur:
            ligne = essai
        else:
            lignes.append(ligne)
            ligne = mot
    if ligne:
        lignes.append(ligne)
    return lignes


def dessiner_avatar(img, draw, chemin_avatar, parle):
    x0, y0, w, h = 930, 210, 300, 440
    if chemin_avatar and Path(chemin_avatar).exists():
        av = Image.open(chemin_avatar).convert("RGBA")
        av.thumbnail((w, h))
        img.paste(av, (x0 + (w - av.width) // 2, y0 + h - av.height), av)
        return
    # avatar simple par défaut (remplaçable par --avatar image.png)
    draw.rounded_rectangle((x0 + 50, y0 + 190, x0 + 250, y0 + h), 40, fill="#3b6ea5")       # corps
    draw.ellipse((x0 + 85, y0 + 40, x0 + 215, y0 + 190), fill="#f1c9a5")                    # tête
    draw.pieslice((x0 + 80, y0 + 20, x0 + 220, y0 + 150), 180, 360, fill="#4a3426")           # cheveux
    draw.ellipse((x0 + 115, y0 + 95, x0 + 127, y0 + 107), fill="#222")
    draw.ellipse((x0 + 173, y0 + 95, x0 + 185, y0 + 107), fill="#222")
    if parle:
        draw.ellipse((x0 + 135, y0 + 140, x0 + 165, y0 + 165), fill="#8a2d2d")
    else:
        draw.arc((x0 + 130, y0 + 135, x0 + 170, y0 + 160), 20, 160, fill="#8a2d2d", width=3)


def dessiner(titre, idee, sous_titre, num, total, chemin_avatar=None, parle=True):
    img = Image.new("RGB", (L, H), "#e8e2d6")                       # mur
    d = ImageDraw.Draw(img)
    d.rectangle((0, 560, L, H), fill="#b98b5b")                      # sol
    d.rectangle((0, 0, L, 64), fill="#1f3a5f")                       # bandeau
    d.text((24, 16), titre, font=police(30, True), fill="white")
    d.text((L - 190, 20), f"Partie {num}/{total}", font=police(24), fill="#cfe0f5")
    d.rounded_rectangle((60, 100, 900, 470), 14, fill="#2f5d50", outline="#8b6b3e", width=10)   # tableau
    ligne_y = 130
    for l in couper(d, idee, police(34, True), 760):
        d.text((100, ligne_y), l, font=police(34, True), fill="#f4f1e8")
        ligne_y += 46
    d.line((100, ligne_y + 10, 860, ligne_y + 10), fill="#cfd8d3", width=2)
    dessiner_avatar(img, d, chemin_avatar, parle)
    # sous-titres
    fonte = police(30)
    lignes = couper(d, sous_titre, fonte, L - 140)[:4]
    haut = H - 36 - 42 * len(lignes) - 20
    d.rounded_rectangle((50, haut, L - 50, H - 30), 16, fill="#101820")
    for i, l in enumerate(lignes):
        d.text((70, haut + 14 + 42 * i), l, font=fonte, fill="white")
    return img


# ---------- Voix & montage ----------
async def _tts(texte, voix, fichier):
    import edge_tts
    await edge_tts.Communicate(texte, voix).save(str(fichier))


def voix_tts(texte, voix, fichier):
    asyncio.run(_tts(texte, voix, fichier))


def exe_ffmpeg():
    """ffmpeg du PC s'il existe, sinon celui fourni par le paquet imageio-ffmpeg."""
    chemin = shutil.which("ffmpeg")
    if chemin:
        return chemin
    try:
        import imageio_ffmpeg
        return imageio_ffmpeg.get_ffmpeg_exe()
    except Exception:
        return None


def ffmpeg(*args):
    r = subprocess.run([exe_ffmpeg(), "-y", "-loglevel", "error", *map(str, args)], capture_output=True, text=True)
    if r.returncode != 0:
        raise SystemExit(f"ffmpeg a échoué : {r.stderr[:400]}")


def faire_clip(image, audio, sortie):
    ffmpeg("-loop", 1, "-framerate", 25, "-i", image, "-i", audio,
           "-c:v", "libx264", "-tune", "stillimage", "-pix_fmt", "yuv420p", "-r", 25,
           "-c:a", "aac", "-b:a", "128k", "-ar", 44100, "-ac", 2, "-shortest", sortie)


def charger_seance(identifiant):
    fichier = DOSSIER_CACHE / f"{identifiant}.json"
    if fichier.exists():
        return json.loads(fichier.read_text(encoding="utf-8"))
    print(f"{fichier} n'existe pas : je demande la séance à Gemini...")
    import rag_svt as base
    data, chap, s = base.trouver_seance(identifiant)
    if not s:
        raise SystemExit(f"Séance {identifiant} introuvable dans seances.json")
    texte = base.donner_seance(identifiant)
    segments = [x.strip() for x in texte.split("=== SEGMENT ===") if x.strip()]
    res = {"id": s["id"], "titre": s["titre"], "idee_centrale": s.get("idee_centrale"),
           "type": s.get("type"), "duree_min": s.get("duree_min"), "segments": segments}
    DOSSIER_CACHE.mkdir(exist_ok=True)
    fichier.write_text(json.dumps(res, ensure_ascii=False, indent=2), encoding="utf-8")
    return res


def main():
    args = sys.argv[1:]
    if not args:
        print(__doc__)
        return
    identifiant = args[0]
    voix = args[args.index("--voix") + 1] if "--voix" in args else VOIX_PAR_DEFAUT
    avatar = args[args.index("--avatar") + 1] if "--avatar" in args else None
    test = "--test" in args
    if not exe_ffmpeg():
        raise SystemExit("ffmpeg est introuvable. Tape :  pip install imageio-ffmpeg")

    s = charger_seance(identifiant)
    scenes = []
    for i, seg in enumerate(s["segments"], 1):
        for sc in scenes_du_segment(seg):
            scenes.append((i, sc))
    if test:
        scenes = scenes[:3]
    total_seg = len(s["segments"])
    tmp = DOSSIER_VIDEOS / f"_tmp_{identifiant}"
    tmp.mkdir(parents=True, exist_ok=True)
    clips = []
    print(f"Séance {identifiant} : {len(scenes)} scènes, voix {voix}")
    for n, (num, texte) in enumerate(scenes, 1):
        print(f"  scène {n}/{len(scenes)} ...", end="\r")
        mp3, png, mp4 = tmp / f"{n:03}.mp3", tmp / f"{n:03}.png", tmp / f"{n:03}.mp4"
        voix_tts(texte, voix, mp3)
        dessiner(s["titre"], s.get("idee_centrale") or s["titre"], texte, num, total_seg, avatar).save(png)
        faire_clip(png, mp3, mp4)
        clips.append(mp4)
    liste = tmp / "liste.txt"
    liste.write_text("".join(f"file '{c.resolve().as_posix()}'\n" for c in clips), encoding="utf-8")
    sortie = DOSSIER_VIDEOS / f"seance_{identifiant}{'_test' if test else ''}.mp4"
    ffmpeg("-f", "concat", "-safe", 0, "-i", liste, "-c", "copy", sortie)
    shutil.rmtree(tmp, ignore_errors=True)
    print(f"\nTerminé : {sortie}")


if __name__ == "__main__":
    main()
