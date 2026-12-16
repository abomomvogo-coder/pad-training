from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from routers import sessions, presences, demandes, justifications, evaluations, rapports, formulaires, organisation

DESCRIPTION = """
API des sessions de formation **PAD Training** (Port Autonome de Douala).

L'**organisateur** enregistre les employés et les superviseurs, puis crée les sessions :
la **clé** de chaque session est générée et envoyée par mail au superviseur.

Le superviseur ajoute une session dans l'application mobile avec sa **clé** (reçue par mail),
suit son **tableau de bord**, marque chaque participant **présent, partiel ou absent**,
clôture la session, **envoie** les demandes de justification et les fiches d'évaluation,
rédige le **rapport** et le télécharge en PDF.
"""

TAGS = [
    {"name": "Organisation", "description": "Espace organisateur : employés, superviseurs et création des sessions."},
    {"name": "Sessions", "description": "Ouvrir une session, voir son tableau de bord et son bilan, la clôturer."},
    {"name": "Présences", "description": "Marquer chaque participant présent, partiel ou absent."},
    {"name": "Demandes", "description": "Envoyer les liens de justification et d'évaluation aux participants."},
    {"name": "Justifications", "description": "Justifications des participants partiels ou absents."},
    {"name": "Évaluations", "description": "Commentaires des participants présents ou partiels sur la formation."},
    {"name": "Rapport", "description": "Rapport du superviseur et téléchargement du rapport complet en PDF."},
    {"name": "Formulaires (employés)", "description": "Pages ouvertes par les employés depuis le lien reçu par mail."},
]

app = FastAPI(
    title="API PAD Training",
    description=DESCRIPTION,
    version="1.0.0",
    openapi_tags=TAGS,
)

# Autorise l'application Flutter lancée dans Chrome (tests sur l'ordinateur) à appeler l'API.
# Sur le téléphone, l'application appelle l'API directement : pas besoin de cette règle.
app.add_middleware(
    CORSMiddleware,
    allow_origin_regex=r"http://(localhost|127\.0\.0\.1)(:\d+)?",
    allow_methods=["GET", "POST", "PUT"],
    allow_headers=["*"],
)

app.include_router(organisation.router, prefix="/api/v1")
app.include_router(sessions.router, prefix="/api/v1")
app.include_router(presences.router, prefix="/api/v1")
app.include_router(demandes.router, prefix="/api/v1")
app.include_router(justifications.router, prefix="/api/v1")
app.include_router(evaluations.router, prefix="/api/v1")
app.include_router(rapports.router, prefix="/api/v1")
app.include_router(formulaires.router)


@app.get("/", tags=["Accueil"], summary="Vérifier que l'API fonctionne")
def accueil():
    return {"message": "Bienvenue sur l'API PAD Training", "documentation": "/docs"}