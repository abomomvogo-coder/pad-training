import os
from typing import Annotated

from fastapi import HTTPException, Path
from sqlmodel import Session, select

from models import (
    SessionFormation,
    Presence,
    Justification,
    Evaluation,
    Demande,
    EtatRapport,
    StatutPresence,
    SessionLecture,
    ParticipantStatut,
    Bilan,
    TableauBord,
    JustificationLecture,
    EvaluationLecture,
    DemandeLecture,
)

# Qui reçoit quoi :
# - justification : les participants partiels et absents ;
# - évaluation : ceux qui ont pris part à la session (présents et partiels).
DOIVENT_JUSTIFIER = [StatutPresence.partiel, StatutPresence.absent]
PEUVENT_EVALUER = [StatutPresence.present, StatutPresence.partiel]

# La clé d'une session : 8 chiffres séparés par un tiret, par exemple 4821-7365.
CleSession = Annotated[str, Path(pattern=r"^\d{4}-\d{4}$", description="Clé de session, par exemple 4821-7365")]


def trouver_session(db: Session, cle: str) -> SessionFormation:
    requete = select(SessionFormation).where(SessionFormation.cle == cle)
    formation = db.exec(requete).first()
    if formation is None:
        raise HTTPException(status_code=404, detail="Clé de session invalide")
    return formation


def vers_session_lecture(formation: SessionFormation) -> SessionLecture:
    superviseur = formation.superviseur
    return SessionLecture(
        cle=formation.cle,
        titre=formation.titre,
        lieu=formation.lieu,
        date_session=formation.date_session,
        date_fin=formation.date_fin,
        heure_debut=formation.heure_debut,
        heure_fin=formation.heure_fin,
        etat=formation.etat,
        superviseur=f"{superviseur.prenom} {superviseur.nom}" if superviseur else None,
    )


def calculer_bilan(formation: SessionFormation) -> Bilan:
    presents = 0
    partiels = 0
    absents = 0
    a_renseigner = 0
    for presence in formation.presences:
        if presence.statut == StatutPresence.present:
            presents += 1
        elif presence.statut == StatutPresence.partiel:
            partiels += 1
        elif presence.statut == StatutPresence.absent:
            absents += 1
        else:
            a_renseigner += 1

    inscrits = len(formation.presences)
    return Bilan(
        titre=formation.titre,
        etat=formation.etat,
        inscrits=inscrits,
        presents=presents,
        partiels=partiels,
        absents=absents,
        a_renseigner=a_renseigner,
        resume=f"{presents} présents sur {inscrits}",
    )


def calculer_tableau_bord(formation: SessionFormation) -> TableauBord:
    evaluables = [p for p in formation.presences if p.statut in PEUVENT_EVALUER]
    a_justifier = [p for p in formation.presences if p.statut in DOIVENT_JUSTIFIER]
    evaluations_recues = sum(1 for p in evaluables if p.evaluation is not None)
    justifications_recues = sum(1 for p in a_justifier if p.justification is not None)

    if formation.rapport is None:
        etat_rapport = EtatRapport.non_redige
    elif formation.rapport.finalise:
        etat_rapport = EtatRapport.finalise
    else:
        etat_rapport = EtatRapport.brouillon

    return TableauBord(
        session=vers_session_lecture(formation),
        bilan=calculer_bilan(formation),
        evaluables=len(evaluables),
        evaluations_recues=evaluations_recues,
        a_justifier=len(a_justifier),
        justifications_recues=justifications_recues,
        evaluations_en_attente=len(evaluables) - evaluations_recues,
        justifications_en_attente=len(a_justifier) - justifications_recues,
        rapport=etat_rapport,
    )


def vers_participant_statut(presence: Presence) -> ParticipantStatut:
    participant = presence.participant
    return ParticipantStatut(
        presence_id=presence.id,
        nom=participant.nom,
        prenom=participant.prenom,
        matricule=participant.matricule,
        service=participant.service,
        statut=presence.statut,
        heure_arrivee=presence.heure_arrivee,
        heure_depart=presence.heure_depart,
        justifie=presence.justification is not None,
        evalue=presence.evaluation is not None,
    )


def vers_justification_lecture(justification: Justification) -> JustificationLecture:
    presence = justification.presence
    return JustificationLecture(
        id=justification.id,
        presence_id=presence.id,
        nom=presence.participant.nom,
        prenom=presence.participant.prenom,
        statut=presence.statut,
        motif=justification.motif,
    )


def vers_evaluation_lecture(evaluation: Evaluation) -> EvaluationLecture:
    presence = evaluation.presence
    return EvaluationLecture(
        id=evaluation.id,
        presence_id=presence.id,
        nom=presence.participant.nom,
        prenom=presence.participant.prenom,
        commentaire=evaluation.commentaire,
    )


# Le lien personnel que l'employé reçoit par mail (adresse des formulaires + jeton secret).
def construire_lien(demande: Demande) -> str:
    url = os.getenv("URL_FORMULAIRES", "http://localhost:8000/formulaires")
    return f"{url}/{demande.type.value}/{demande.jeton}"


def vers_demande_lecture(demande: Demande) -> DemandeLecture:
    presence = demande.presence
    participant = presence.participant
    return DemandeLecture(
        presence_id=presence.id,
        nom=participant.nom,
        prenom=participant.prenom,
        email=participant.email,
        statut=presence.statut,
        type=demande.type,
        lien=construire_lien(demande),
        date_envoi=demande.date_envoi,
    )