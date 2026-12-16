from fastapi import APIRouter, Depends, HTTPException
from sqlmodel import Session

from database import obtenir_db
from models import EtatSession, SessionLecture, Bilan, TableauBord
from services import CleSession, trouver_session, vers_session_lecture, calculer_bilan, calculer_tableau_bord

router = APIRouter(prefix="/sessions", tags=["Sessions"])


@router.get(
    "/{cle}",
    response_model=SessionLecture,
    summary="Ouvrir une session avec sa clé",
)
def ouvrir_session(cle: CleSession, db: Session = Depends(obtenir_db)):
    return vers_session_lecture(trouver_session(db, cle))


@router.get(
    "/{cle}/tableau-de-bord",
    response_model=TableauBord,
    summary="Tableau de bord : présences, évaluations, justifications et rapport",
)
def voir_tableau_bord(cle: CleSession, db: Session = Depends(obtenir_db)):
    return calculer_tableau_bord(trouver_session(db, cle))


@router.get(
    "/{cle}/bilan",
    response_model=Bilan,
    summary="Voir le bilan de présence de la session",
)
def voir_bilan(cle: CleSession, db: Session = Depends(obtenir_db)):
    return calculer_bilan(trouver_session(db, cle))


@router.post(
    "/{cle}/cloture",
    response_model=Bilan,
    summary="Clôturer la session (toutes les présences doivent être renseignées)",
)
def cloturer_session(cle: CleSession, db: Session = Depends(obtenir_db)):
    formation = trouver_session(db, cle)
    if formation.etat == EtatSession.terminee:
        raise HTTPException(status_code=400, detail="La session est déjà clôturée")

    bilan = calculer_bilan(formation)
    if bilan.a_renseigner > 0:
        raise HTTPException(
            status_code=400,
            detail=f"Renseignez d'abord toutes les présences ({bilan.a_renseigner} restante(s))",
        )

    formation.etat = EtatSession.terminee
    db.add(formation)
    db.commit()
    db.refresh(formation)
    return calculer_bilan(formation)