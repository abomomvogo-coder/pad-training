from fastapi import APIRouter, Depends, HTTPException
from sqlmodel import Session

from database import obtenir_db
from models import (
    Presence,
    Justification,
    JustificationCreation,
    JustificationLecture,
)
from services import CleSession, DOIVENT_JUSTIFIER, trouver_session, vers_justification_lecture

router = APIRouter(tags=["Justifications"])


@router.post(
    "/justifications",
    response_model=JustificationLecture,
    status_code=201,
    summary="Envoyer une justification (participant partiel ou absent)",
)
def envoyer_justification(donnees: JustificationCreation, db: Session = Depends(obtenir_db)):
    presence = db.get(Presence, donnees.presence_id)
    if presence is None:
        raise HTTPException(status_code=404, detail="Présence introuvable")
    if presence.statut not in DOIVENT_JUSTIFIER:
        raise HTTPException(status_code=400, detail="Seuls les participants partiels ou absents justifient")
    if presence.justification is not None:
        raise HTTPException(status_code=400, detail="Justification déjà envoyée")

    justification = Justification(presence_id=presence.id, motif=donnees.motif)
    db.add(justification)
    db.commit()
    db.refresh(justification)
    return vers_justification_lecture(justification)


@router.get(
    "/sessions/{cle}/justifications",
    response_model=list[JustificationLecture],
    summary="Lister les justifications d'une session",
)
def lister_justifications(cle: CleSession, db: Session = Depends(obtenir_db)):
    formation = trouver_session(db, cle)
    liste = []
    for presence in formation.presences:
        if presence.justification is not None:
            liste.append(vers_justification_lecture(presence.justification))
    return liste