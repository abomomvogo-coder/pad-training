from fastapi import APIRouter, Depends, HTTPException
from sqlmodel import Session

from database import obtenir_db
from models import (
    Presence,
    Evaluation,
    EvaluationCreation,
    EvaluationLecture,
    EvaluationsResume,
)
from services import CleSession, PEUVENT_EVALUER, trouver_session, vers_evaluation_lecture

router = APIRouter(tags=["Évaluations"])


@router.post(
    "/sessions/{cle}/evaluations",
    response_model=EvaluationLecture,
    status_code=201,
    summary="Saisir un commentaire reçu hors application (participant présent ou partiel)",
)
def envoyer_evaluation(cle: CleSession, donnees: EvaluationCreation, db: Session = Depends(obtenir_db)):
    # Même protection que pour les justifications : la clé de session est exigée.
    formation = trouver_session(db, cle)
    presence = db.get(Presence, donnees.presence_id)
    if presence is None or presence.session_id != formation.id:
        raise HTTPException(status_code=404, detail="Ce participant n'est pas inscrit à cette session")
    if presence.statut not in PEUVENT_EVALUER:
        raise HTTPException(status_code=400, detail="Seuls les participants présents ou partiels évaluent")
    if presence.evaluation is not None:
        raise HTTPException(status_code=400, detail="Évaluation déjà envoyée")

    evaluation = Evaluation(presence_id=presence.id, commentaire=donnees.commentaire)
    db.add(evaluation)
    db.commit()
    db.refresh(evaluation)
    return vers_evaluation_lecture(evaluation)


@router.get(
    "/sessions/{cle}/evaluations",
    response_model=EvaluationsResume,
    summary="Lister les commentaires des participants sur la formation",
)
def lister_evaluations(cle: CleSession, db: Session = Depends(obtenir_db)):
    formation = trouver_session(db, cle)
    liste = []
    for presence in formation.presences:
        if presence.evaluation is not None:
            liste.append(vers_evaluation_lecture(presence.evaluation))
    return EvaluationsResume(nombre=len(liste), evaluations=liste)