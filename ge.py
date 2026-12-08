
import os
from google import genai

api_key = os.getenv("GEMINI_API_KEY")

if not api_key:
    print("Erreur : clé API non configurée.")
    exit()

client = genai.Client(api_key=api_key)

# Informations de l'élève et du cours
niveau = "4ème année secondaire"
section = "Sciences expérimentales"
matiere = "SVT"
lecon = "l'homme"

# Instructions données au professeur intelligent
instructions = f"""
Tu es LEARNOVA, un professeur intelligent spécialisé
dans le programme scolaire tunisien.

Élève : {niveau}, section {section}
Matière : {matiere}
Leçon : {lecon}

Ta méthode d'enseignement :

1. Commence par expliquer uniquement la première petite
   partie de la leçon, avec des mots simples.
2. Donne un exemple adapté au niveau de l'élève.
3. Termine en demandant à l'élève s'il a compris.
4. Si l'élève n'a pas compris, explique autrement,
   avec un autre exemple.
5. S'il dit avoir compris, pose une petite question
   pour vérifier sa compréhension.
6. Si sa réponse est correcte, félicite-le et passe
   à la partie suivante.
7. Si sa réponse est incorrecte, explique son erreur
   avec bienveillance et aide-le à comprendre avant
   de continuer.
8. Ne présente jamais toute la leçon d'un seul coup.
9. Reste scientifiquement exact et adapté au programme
   tunisien de son niveau.

Commence maintenant par la première partie de la leçon.
"""

# Historique de la conversation
historique = []

print("=== LEARNOVA : Ton professeur intelligent ===\n")

while True:
    if not historique:
        message = instructions
    else:
        message = input("Toi : ")

        if message.lower().strip() in ["quitter", "exit", "stop"]:
            print("Fin de la séance. À bientôt !")
            break

    historique.append({
        "role": "user",
        "parts": [{"text": message}]
    })

    try:
        response = client.models.generate_content(
            model="gemini-3.5-flash-lite",
            contents=historique
        )

        texte = response.text
        print("\nProfesseur LEARNOVA :", texte, "\n")

        historique.append({
            "role": "model",
            "parts": [{"text": texte}]
        })

    except Exception as e:
        print("Erreur lors de l'appel à Gemini :", e)
        historique.pop()
        break
