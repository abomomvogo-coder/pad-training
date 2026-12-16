from fastapi import APIRouter, Depends, HTTPException
from sqlmodel import Session

from database import obtenir_db
from models import EtatSession, PresencesSaisie, ParticipantStatut, StatutPresence
from services import CleSession, trouver_session, vers_participant_statut

router = APIRouter(prefix="/sessions", tags=["Présences"])


@router.get(
    "/{cle}/presences",
    response_model=list[ParticipantStatut],
    summary="Lister les participants et leur statut",
)
def lister_presences(cle: CleSession, db: Session = Depends(obtenir_db)):
    formation = trouver_session(db, cle)
    presences = sorted(formation.presences, key=lambda p: (p.participant.nom, p.participant.prenom))
    return [vers_participant_statut(presence) for presence in presences]


@router.put(
    "/{cle}/presences",
    response_model=list[ParticipantStatut],
    summary="Enregistrer les statuts choisis par le superviseur (Présent, Partiel, Absent)",
)
def enregistrer_presences(cle: CleSession, donnees: PresencesSaisie, db: Session = Depends(obtenir_db)):
    formation = trouver_session(db, cle)
    if formation.etat == EtatSession.terminee:
        raise HTTPException(status_code=400, detail="La session est clôturée")

    presences = {presence.id: presence for presence in formation.presences}
    for saisie in donnees.statuts:
        presence = presences.get(saisie.presence_id)
        if presence is None:
            raise HTTPException(status_code=404, detail="Ce participant n'est pas inscrit à cette session")
        if saisie.heure_arrivee and saisie.heure_depart and saisie.heure_depart <= saisie.heure_arrivee:
            raise HTTPException(status_code=400, detail="L'heure de départ doit être après l'heure d'arrivée")
        presence.statut = saisie.statut
        # Un absent n'a ni heure d'arrivée ni heure de départ (RG-03).
        if saisie.statut == StatutPresence.absent:
            presence.heure_arrivee = None
            presence.heure_depart = None
        else:
            if saisie.heure_arrivee is not None:
                presence.heure_arrivee = saisie.heure_arrivee
            if saisie.heure_depart is not None:
                presence.heure_depart = saisie.heure_depart
        db.add(presence)

    db.commit()
    db.refresh(formation)
    return lister_presences(cle, db)