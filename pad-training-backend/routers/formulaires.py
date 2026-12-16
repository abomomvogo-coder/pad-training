import html
import uuid

from fastapi import APIRouter, Depends, HTTPException
from fastapi.responses import HTMLResponse
from sqlmodel import Session, SQLModel, Field, select

from database import obtenir_db
from models import Demande, Evaluation, Justification, StatutPresence, TypeDemande

router = APIRouter(prefix="/formulaires", tags=["Formulaires (employés)"])


class ReponseJustification(SQLModel):
    motif: str = Field(min_length=3, max_length=500)


class ReponseEvaluation(SQLModel):
    commentaire: str = Field(min_length=3, max_length=500)


def trouver_demande(db: Session, jeton: uuid.UUID, type_demande: TypeDemande) -> Demande:
    requete = select(Demande).where(Demande.jeton == jeton, Demande.type == type_demande)
    demande = db.exec(requete).first()
    if demande is None:
        raise HTTPException(status_code=404, detail="Lien invalide")
    return demande


def page(titre: str, contenu: str) -> HTMLResponse:
    return HTMLResponse(f"""<!DOCTYPE html>
<html lang="fr">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>{titre}</title>
  <style>
    body {{ font-family: Arial, sans-serif; background: #eef2f7; margin: 0; padding: 24px; }}
    .carte {{ max-width: 480px; margin: auto; background: white; padding: 24px; border-radius: 12px; }}
    h1 {{ color: #0D47A1; font-size: 22px; }}
    label {{ display: block; margin-top: 16px; font-weight: bold; }}
    textarea, select {{ width: 100%; box-sizing: border-box; padding: 10px; margin-top: 6px; font-size: 16px; }}
    button {{ margin-top: 20px; width: 100%; padding: 12px; background: #0D47A1; color: white;
              border: none; border-radius: 8px; font-size: 16px; }}
    #message {{ margin-top: 16px; font-weight: bold; }}
    .recap {{ width: 100%; border-collapse: collapse; margin-top: 8px; }}
    .recap td {{ padding: 8px; border-bottom: 1px solid #dde3ec; }}
    .recap td:last-child {{ text-align: right; }}
  </style>
</head>
<body><div class="carte">{contenu}</div></body>
</html>""")


def script_envoi(champs: str) -> str:
    return f"""<p id="message"></p>
<script>
  document.getElementById("formulaire").addEventListener("submit", async (evenement) => {{
    evenement.preventDefault();
    const message = document.getElementById("message");
    const reponse = await fetch(window.location.href, {{
      method: "POST",
      headers: {{ "Content-Type": "application/json" }},
      body: JSON.stringify({champs}),
    }});
    const donnees = await reponse.json();
    if (reponse.ok) {{
      document.getElementById("formulaire").remove();
      message.style.color = "green";
      message.textContent = "Merci, votre réponse a bien été envoyée.";
    }} else {{
      message.style.color = "red";
      message.textContent = typeof donnees.detail === "string" ? donnees.detail : "Vérifiez vos réponses.";
    }}
  }});
</script>"""


LIBELLES_STATUT = {
    StatutPresence.present: "Présent(e)",
    StatutPresence.partiel: "Partiellement présent(e)",
    StatutPresence.absent: "Absent(e)",
}


def en_tete(demande: Demande) -> str:
    presence = demande.presence
    participant = presence.participant
    formation = presence.session
    return (
        f"<p>Bonjour <b>{html.escape(participant.prenom)}</b>,</p>"
        f"<p>Session : <b>{html.escape(formation.titre)}</b> "
        f"du {formation.date_session.strftime('%d/%m/%Y')}</p>"
        '<table class="recap">'
        f"<tr><td>Horaires</td><td>{formation.heure_debut.strftime('%H:%M')} – "
        f"{formation.heure_fin.strftime('%H:%M')}</td></tr>"
        f"<tr><td>Lieu</td><td>{html.escape(formation.lieu or '—')}</td></tr>"
        f"<tr><td>Votre statut</td><td><b>{LIBELLES_STATUT[presence.statut]}</b></td></tr>"
        "</table>"
    )


@router.get("/justification/{jeton}", response_class=HTMLResponse, summary="Page de justification (lien reçu par mail)")
def page_justification(jeton: uuid.UUID, db: Session = Depends(obtenir_db)):
    demande = trouver_demande(db, jeton, TypeDemande.justification)
    if demande.presence.justification is not None:
        return page("Justification", "<h1>Justification</h1><p>Vous avez déjà envoyé votre justification. Merci.</p>")
    contenu = (
        "<h1>Justifier mon absence</h1>" + en_tete(demande)
        + '<form id="formulaire"><label for="motif">Motif</label>'
        + '<textarea id="motif" rows="5" minlength="3" maxlength="500" required></textarea>'
        + "<button type=\"submit\">Envoyer</button></form>"
        + script_envoi('{ motif: document.getElementById("motif").value }')
    )
    return page("Justification", contenu)


@router.post("/justification/{jeton}", status_code=201, summary="Enregistrer la justification envoyée par l'employé")
def recevoir_justification(jeton: uuid.UUID, donnees: ReponseJustification, db: Session = Depends(obtenir_db)):
    demande = trouver_demande(db, jeton, TypeDemande.justification)
    if demande.presence.justification is not None:
        raise HTTPException(status_code=400, detail="Justification déjà envoyée")
    db.add(Justification(presence_id=demande.presence_id, motif=donnees.motif))
    db.commit()
    return {"message": "Justification enregistrée"}


@router.get("/evaluation/{jeton}", response_class=HTMLResponse, summary="Page d'évaluation (lien reçu par mail)")
def page_evaluation(jeton: uuid.UUID, db: Session = Depends(obtenir_db)):
    demande = trouver_demande(db, jeton, TypeDemande.evaluation)
    if demande.presence.evaluation is not None:
        return page("Évaluation", "<h1>Évaluation</h1><p>Vous avez déjà envoyé votre commentaire. Merci.</p>")
    contenu = (
        "<h1>Fiche d'évaluation de la formation</h1>" + en_tete(demande)
        + '<form id="formulaire"><label for="commentaire">Votre commentaire sur la formation</label>'
        + '<textarea id="commentaire" rows="5" minlength="3" maxlength="500" required></textarea>'
        + "<button type=\"submit\">Envoyer</button></form>"
        + script_envoi('{ commentaire: document.getElementById("commentaire").value }')
    )
    return page("Évaluation", contenu)


@router.post("/evaluation/{jeton}", status_code=201, summary="Enregistrer l'évaluation envoyée par l'employé")
def recevoir_evaluation(jeton: uuid.UUID, donnees: ReponseEvaluation, db: Session = Depends(obtenir_db)):
    demande = trouver_demande(db, jeton, TypeDemande.evaluation)
    if demande.presence.evaluation is not None:
        raise HTTPException(status_code=400, detail="Évaluation déjà envoyée")
    db.add(Evaluation(presence_id=demande.presence_id, commentaire=donnees.commentaire))
    db.commit()
    return {"message": "Évaluation enregistrée"}