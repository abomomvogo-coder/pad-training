from fastapi.testclient import TestClient

from main import app
from seed import reinitialiser_base, remplir, CLE_SESSION_1, CLE_SESSION_2

client = TestClient(app)
reussis = 0
rates = 0

S1 = f"/api/v1/sessions/{CLE_SESSION_1}"
S2 = f"/api/v1/sessions/{CLE_SESSION_2}"


def verifier(nom, condition):
    global reussis, rates
    if condition:
        reussis += 1
        print(f"✅ {nom}")
    else:
        rates += 1
        print(f"❌ {nom}")


print("Remise à zéro de la base MySQL...")
reinitialiser_base()
remplir()
print()

# Les numéros de présence, retrouvés par matricule
ids_1 = {p["matricule"]: p["presence_id"] for p in client.get(f"{S1}/presences").json()}
ids_2 = {p["matricule"]: p["presence_id"] for p in client.get(f"{S2}/presences").json()}

print("--- Sessions ---")
r = client.get("/")
verifier("La page d'accueil répond", r.status_code == 200)

r = client.get(S1)
verifier("Bonne clé : la session s'ouvre", r.status_code == 200 and r.json()["titre"] == "Sécurité informatique")

r = client.get("/api/v1/sessions/0000-0000")
verifier("Clé inconnue : refusée (404)", r.status_code == 404)

r = client.get("/api/v1/sessions/PAD-2026-001")
verifier("Clé mal formée (pas 8 chiffres) : refusée (422)", r.status_code == 422)

r = client.get(f"{S2}/tableau-de-bord")
t = r.json()
verifier("Tableau de bord session 2 : 6 inscrits, 6 à renseigner", t["bilan"]["inscrits"] == 6 and t["bilan"]["a_renseigner"] == 6)
verifier("Tableau de bord session 2 : rapport non rédigé", t["rapport"] == "non_redige")

print()
print("--- Présences ---")
r = client.put(f"{S2}/presences", json={"statuts": [
    {"presence_id": ids_2["PAD001"], "statut": "present"},
    {"presence_id": ids_2["PAD002"], "statut": "partiel"},
    {"presence_id": ids_2["PAD003"], "statut": "absent"},
]})
verifier("Le superviseur enregistre 3 statuts", r.status_code == 200)

r = client.put(f"{S2}/presences", json={"statuts": [{"presence_id": ids_2["PAD001"], "statut": "retard"}]})
verifier("Statut inconnu (pas dans l'énumération) : refusé (422)", r.status_code == 422)

r = client.put(f"{S2}/presences", json={"statuts": [{"presence_id": ids_1["PAD001"], "statut": "present"}]})
verifier("Participant d'une autre session : refusé (404)", r.status_code == 404)

r = client.get(f"{S2}/bilan")
b = r.json()
verifier(
    "Bilan session 2 : 1 présent, 1 partiel, 1 absent, 3 à renseigner",
    b["presents"] == 1 and b["partiels"] == 1 and b["absents"] == 1 and b["a_renseigner"] == 3,
)

r = client.post(f"{S2}/cloture")
verifier("Clôture refusée tant que des présences manquent (400)", r.status_code == 400)

print()
print("--- Justifications ---")
r = client.post("/api/v1/justifications", json={"presence_id": ids_1["PAD003"], "motif": "Embouteillages"})
verifier("Paul (partiel) peut se justifier (201)", r.status_code == 201)

r = client.post("/api/v1/justifications", json={"presence_id": ids_1["PAD003"], "motif": "Encore une fois"})
verifier("Paul ne peut pas se justifier deux fois (400)", r.status_code == 400)

r = client.post("/api/v1/justifications", json={"presence_id": ids_1["PAD001"], "motif": "Test"})
verifier("Jean (présent) ne peut pas se justifier (400)", r.status_code == 400)

r = client.get(f"{S1}/justifications")
verifier("Le superviseur voit 1 justification", len(r.json()) == 1)

print()
print("--- Évaluations ---")
r = client.post("/api/v1/evaluations", json={"presence_id": ids_1["PAD001"], "commentaire": "Clair"})
verifier("Jean (présent) peut évaluer (201)", r.status_code == 201)

r = client.post("/api/v1/evaluations", json={"presence_id": ids_1["PAD001"], "commentaire": "Encore"})
verifier("Jean ne peut pas évaluer deux fois (400)", r.status_code == 400)

r = client.post("/api/v1/evaluations", json={"presence_id": ids_1["PAD002"], "commentaire": "x"})
verifier("Un commentaire trop court est refusé (422)", r.status_code == 422)

r = client.post("/api/v1/evaluations", json={"presence_id": ids_1["PAD004"], "commentaire": "Test"})
verifier("Rose (absente) ne peut pas évaluer (400)", r.status_code == 400)

client.post("/api/v1/evaluations", json={"presence_id": ids_1["PAD002"], "commentaire": "Très bien"})
r = client.get(f"{S1}/evaluations")
verifier("2 commentaires reçus", r.json()["nombre"] == 2)

print()
print("--- Clôture et envois ---")
r = client.post(f"{S1}/demandes/evaluations")
verifier("Envoi refusé avant la clôture (400)", r.status_code == 400)

r = client.post(f"{S1}/cloture")
verifier("La session se clôture", r.status_code == 200 and r.json()["etat"] == "terminee")

r = client.post(f"{S1}/cloture")
verifier("Impossible de clôturer deux fois (400)", r.status_code == 400)

r = client.put(f"{S1}/presences", json={"statuts": [{"presence_id": ids_1["PAD001"], "statut": "absent"}]})
verifier("Présences bloquées après la clôture (400)", r.status_code == 400)

r = client.post(f"{S1}/demandes/evaluations")
verifier("Fiche d'évaluation envoyée aux 3 non-répondants", r.status_code == 200 and len(r.json()) == 3)

r = client.post(f"{S1}/demandes/justifications")
verifier("Justification demandée à Rose seulement (Paul a déjà répondu)", len(r.json()) == 1)

t = client.get(f"{S1}/tableau-de-bord").json()
verifier("Tableau de bord : 2 évaluations sur 5", t["evaluations_recues"] == 2 and t["evaluables"] == 5)

print()
print("--- Rapport ---")
r = client.put(f"{S1}/rapport", json={"deroulement": "", "finalise": True})
verifier("Rapport final sans déroulement : refusé (400)", r.status_code == 400)

r = client.put(f"{S1}/rapport", json={"deroulement": "Session tenue à l'heure.", "points_forts": "Bonne participation"})
verifier("Brouillon enregistré", r.status_code == 200 and r.json()["etat"] == "brouillon")

r = client.put(f"{S1}/rapport", json={"deroulement": "Session tenue à l'heure.", "finalise": True})
verifier("Rapport finalisé", r.json()["etat"] == "finalise")

r = client.get(f"{S1}/rapport/pdf")
verifier("Le rapport PDF se télécharge", r.status_code == 200 and r.content[:4] == b"%PDF")

print()
print(f"Résultat : {reussis} réussis, {rates} ratés")