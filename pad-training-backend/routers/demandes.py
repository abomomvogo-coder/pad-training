from datetime import datetime

from fastapi import APIRouter, Depends, HTTPException
from sqlmodel import Session

from database import obtenir_db
from models import SessionFormation, Presence, Demande, EtatSession, TypeDemande, DemandeLecture
from envoi_mail import EnvoiMailErreur, envoyer_mail
from services import (
    CleSession,
    DOIVENT_JUSTIFIER,
    PEUVENT_EVALUER,
    trouver_session,
    vers_demande_lecture,
    construire_lien,
)

router = APIRouter(prefix="/sessions", tags=["Demandes"])

SUJETS = {
    TypeDemande.justification: "PAD Training – Justification demandée : {titre}",
    TypeDemande.evaluation: "PAD Training – Fiche d'évaluation : {titre}",
}

TEXTES = {
    TypeDemande.justification: (
        "Bonjour {prenom},\n\n"
        "Vous avez été absent(e) ou partiellement présent(e) à la session "
        "« {titre} » du {date}.\n"
        "Merci de justifier votre absence en cliquant sur ce lien :\n{lien}\n\n"
        "PAD Training – Port Autonome de Douala"
    ),
    TypeDemande.evaluation: (
        "Bonjour {prenom},\n\n"
        "Merci d'avoir participé à la session « {titre} » du {date}.\n"
        "Donnez votre avis sur la formation en remplissant la fiche d'évaluation :\n{lien}\n\n"
        "PAD Training – Port Autonome de Douala"
    ),
}


def a_repondu(presence: Presence, type_demande: TypeDemande) -> bool:
    if type_demande == TypeDemande.justification:
        return presence.justification is not None
    return presence.evaluation is not None


def envoyer_demandes(db: Session, formation: SessionFormation, type_demande: TypeDemande) -> list[DemandeLecture]:
    """Envoie le lien à ceux qui n'ont pas encore répondu (premier envoi ou relance)."""
    if formation.etat != EtatSession.terminee:
        raise HTTPException(status_code=400, detail="Clôturez d'abord la session")

    concernes = DOIVENT_JUSTIFIER if type_demande == TypeDemande.justification else PEUVENT_EVALUER
    envoyees = []
    for presence in formation.presences:
        if presence.statut not in concernes or a_repondu(presence, type_demande):
            continue

        # Relance : on renvoie le même lien. Premier envoi : on crée la demande.
        demande = next((d for d in presence.demandes if d.type == type_demande), None)
        if demande is None:
            demande = Demande(presence_id=presence.id, type=type_demande)
        demande.date_envoi = datetime.now().astimezone()

        try:
            envoyer_mail(
                destinataire=presence.participant.email,
                sujet=SUJETS[type_demande].format(titre=formation.titre),
                texte=TEXTES[type_demande].format(
                    prenom=presence.participant.prenom,
                    titre=formation.titre,
                    date=formation.date_session.strftime("%d/%m/%Y"),
                    lien=construire_lien(demande),
                ),
            )
        except EnvoiMailErreur as erreur:
            raise HTTPException(status_code=502, detail=f"Échec de l'envoi du mail : {erreur}")

        db.add(demande)
        db.commit()
        db.refresh(demande)
        envoyees.append(vers_demande_lecture(demande))
    return envoyees


@router.post(
    "/{cle}/demandes/justifications",
    response_model=list[DemandeLecture],
    summary="Demander les justifications (partiels et absents qui n'ont pas encore répondu)",
)
def envoyer_demandes_justification(cle: CleSession, db: Session = Depends(obtenir_db)):
    formation = trouver_session(db, cle)
    return envoyer_demandes(db, formation, TypeDemande.justification)


@router.post(
    "/{cle}/demandes/evaluations",
    response_model=list[DemandeLecture],
    summary="Envoyer la fiche d'évaluation (présents et partiels qui n'ont pas encore répondu)",
)
def envoyer_fiches_evaluation(cle: CleSession, db: Session = Depends(obtenir_db)):
    formation = trouver_session(db, cle)
    return envoyer_demandes(db, formation, TypeDemande.evaluation)


@router.get(
    "/{cle}/demandes",
    response_model=list[DemandeLecture],
    summary="Lister les demandes déjà envoyées",
)
def lister_demandes(cle: CleSession, db: Session = Depends(obtenir_db)):
    formation = trouver_session(db, cle)
    liste = []
    for presence in formation.presences:
        for demande in presence.demandes:
            liste.append(vers_demande_lecture(demande))
    return liste