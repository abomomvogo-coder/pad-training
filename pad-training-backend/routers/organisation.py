import os
import re
import secrets

from fastapi import APIRouter, Depends, Header, HTTPException
from sqlmodel import Session, select

from database import obtenir_db
from envoi_mail import EnvoiMailErreur, envoyer_mail
from models import (
    EtatSession,
    Participant,
    Presence,
    SessionFormation,
    Superviseur,
    ParticipantCreation,
    SuperviseurCreation,
    SessionCreation,
    SessionModification,
    InscriptionsAjout,
    ParticipantLecture,
    SuperviseurLecture,
    ImportResultat,
    SessionResume,
    generer_cle,
)

FORMAT_EMAIL = re.compile(r"^[^@\s]+@[^@\s]+\.[^@\s]+$")


def verifier_organisateur(x_cle_organisateur: str = Header(default="")) -> None:
    """Seul l'organisateur (qui connaît la clé du .env) peut utiliser ces routes."""
    cle_attendue = os.getenv("CLE_ORGANISATEUR", "")
    if not cle_attendue:
        raise HTTPException(status_code=503, detail="L'espace organisateur n'est pas configuré")
    if not secrets.compare_digest(x_cle_organisateur, cle_attendue):
        raise HTTPException(status_code=401, detail="Code organisateur incorrect")


router = APIRouter(
    prefix="/organisation",
    tags=["Organisation"],
    dependencies=[Depends(verifier_organisateur)],
)


# ---------------------------------------------------------------
# Outils
# ---------------------------------------------------------------

def verifier_email(email: str) -> str:
    email = email.strip().lower()
    if not FORMAT_EMAIL.match(email):
        raise HTTPException(status_code=400, detail=f"Adresse email invalide : {email}")
    return email


def verifier_dates(donnees: SessionCreation | SessionModification) -> None:
    if donnees.heure_fin <= donnees.heure_debut:
        raise HTTPException(status_code=400, detail="L'heure de fin doit être après l'heure de début")
    if donnees.date_fin is not None and donnees.date_fin < donnees.date_session:
        raise HTTPException(status_code=400, detail="La date de fin doit être après la date de début")


def trouver_superviseur(db: Session, superviseur_id: int) -> Superviseur:
    superviseur = db.get(Superviseur, superviseur_id)
    if superviseur is None:
        raise HTTPException(status_code=404, detail="Superviseur introuvable")
    return superviseur


def trouver_participants(db: Session, participant_ids: list[int]) -> list[Participant]:
    participants = []
    for participant_id in dict.fromkeys(participant_ids):
        participant = db.get(Participant, participant_id)
        if participant is None:
            raise HTTPException(status_code=404, detail=f"Employé introuvable (id {participant_id})")
        participants.append(participant)
    return participants


def trouver_formation(db: Session, session_id: int) -> SessionFormation:
    formation = db.get(SessionFormation, session_id)
    if formation is None:
        raise HTTPException(status_code=404, detail="Session introuvable")
    return formation


def vers_superviseur_lecture(superviseur: Superviseur | None) -> SuperviseurLecture | None:
    if superviseur is None:
        return None
    return SuperviseurLecture(
        id=superviseur.id, nom=superviseur.nom, prenom=superviseur.prenom, email=superviseur.email
    )


def vers_session_resume(formation: SessionFormation) -> SessionResume:
    return SessionResume(
        id=formation.id,
        cle=formation.cle,
        titre=formation.titre,
        lieu=formation.lieu,
        date_session=formation.date_session,
        date_fin=formation.date_fin,
        heure_debut=formation.heure_debut,
        heure_fin=formation.heure_fin,
        etat=formation.etat,
        superviseur=vers_superviseur_lecture(formation.superviseur),
        inscrits=len(formation.presences),
    )


def envoyer_cle(formation: SessionFormation, superviseur: Superviseur) -> None:
    """Envoie la clé de la session au superviseur par mail."""
    try:
        envoyer_mail(
            destinataire=superviseur.email,
            sujet=f"PAD Training – Votre clé de session : {formation.titre}",
            texte=(
                f"Bonjour {superviseur.prenom},\n\n"
                f"Vous supervisez la session « {formation.titre} » "
                f"du {formation.date_session.strftime('%d/%m/%Y')}"
                + (f" au {formation.date_fin.strftime('%d/%m/%Y')}" if formation.date_fin else "")
                + ", "
                f"de {formation.heure_debut.strftime('%H:%M')} à {formation.heure_fin.strftime('%H:%M')}.\n\n"
                f"Votre clé de session (à saisir dans l'application) :\n{formation.cle}\n\n"
                "PAD Training – Port Autonome de Douala"
            ),
        )
    except EnvoiMailErreur as erreur:
        raise HTTPException(status_code=502, detail=f"Échec de l'envoi du mail : {erreur}")


# ---------------------------------------------------------------
# Employés
# ---------------------------------------------------------------

@router.get("/participants", response_model=list[ParticipantLecture], summary="Lister les employés")
def lister_participants(db: Session = Depends(obtenir_db)):
    return db.exec(select(Participant).order_by(Participant.nom, Participant.prenom)).all()


def creer_participant(db: Session, donnees: ParticipantCreation) -> Participant:
    email = verifier_email(donnees.email)
    matricule = donnees.matricule.strip().upper()
    if db.exec(select(Participant).where(Participant.matricule == matricule)).first():
        raise HTTPException(status_code=400, detail=f"Le matricule {matricule} existe déjà")
    if db.exec(select(Participant).where(Participant.email == email)).first():
        raise HTTPException(status_code=400, detail=f"L'email {email} existe déjà")
    participant = Participant(
        nom=donnees.nom.strip(),
        prenom=donnees.prenom.strip(),
        email=email,
        matricule=matricule,
        service=donnees.service.strip(),
    )
    db.add(participant)
    return participant


@router.post("/participants", response_model=ParticipantLecture, status_code=201, summary="Ajouter un employé")
def ajouter_participant(donnees: ParticipantCreation, db: Session = Depends(obtenir_db)):
    participant = creer_participant(db, donnees)
    db.commit()
    db.refresh(participant)
    return participant


@router.post(
    "/participants/lot",
    response_model=ImportResultat,
    summary="Importer plusieurs employés d'un coup (fichier CSV lu par l'application)",
)
def importer_participants(donnees: list[ParticipantCreation], db: Session = Depends(obtenir_db)):
    crees = 0
    ignores = []
    for ligne in donnees:
        try:
            creer_participant(db, ligne)
            crees += 1
        except HTTPException:
            ignores.append(ligne.matricule)
    db.commit()
    return ImportResultat(crees=crees, ignores=ignores)


@router.put("/participants/{participant_id}", response_model=ParticipantLecture, summary="Modifier un employé")
def modifier_participant(participant_id: int, donnees: ParticipantCreation, db: Session = Depends(obtenir_db)):
    participant = db.get(Participant, participant_id)
    if participant is None:
        raise HTTPException(status_code=404, detail="Employé introuvable")
    email = verifier_email(donnees.email)
    matricule = donnees.matricule.strip().upper()
    autre = db.exec(select(Participant).where(Participant.matricule == matricule)).first()
    if autre is not None and autre.id != participant.id:
        raise HTTPException(status_code=400, detail=f"Le matricule {matricule} existe déjà")
    autre = db.exec(select(Participant).where(Participant.email == email)).first()
    if autre is not None and autre.id != participant.id:
        raise HTTPException(status_code=400, detail=f"L'email {email} existe déjà")
    participant.nom = donnees.nom.strip()
    participant.prenom = donnees.prenom.strip()
    participant.email = email
    participant.matricule = matricule
    participant.service = donnees.service.strip()
    db.add(participant)
    db.commit()
    db.refresh(participant)
    return participant


# ---------------------------------------------------------------
# Superviseurs
# ---------------------------------------------------------------

@router.get("/superviseurs", response_model=list[SuperviseurLecture], summary="Lister les superviseurs")
def lister_superviseurs(db: Session = Depends(obtenir_db)):
    return db.exec(select(Superviseur).order_by(Superviseur.nom, Superviseur.prenom)).all()


@router.post("/superviseurs", response_model=SuperviseurLecture, status_code=201, summary="Ajouter un superviseur")
def ajouter_superviseur(donnees: SuperviseurCreation, db: Session = Depends(obtenir_db)):
    email = verifier_email(donnees.email)
    if db.exec(select(Superviseur).where(Superviseur.email == email)).first():
        raise HTTPException(status_code=400, detail=f"L'email {email} existe déjà")
    superviseur = Superviseur(nom=donnees.nom.strip(), prenom=donnees.prenom.strip(), email=email)
    db.add(superviseur)
    db.commit()
    db.refresh(superviseur)
    return superviseur


# ---------------------------------------------------------------
# Sessions
# ---------------------------------------------------------------

@router.get("/sessions", response_model=list[SessionResume], summary="Lister toutes les sessions")
def lister_sessions(db: Session = Depends(obtenir_db)):
    requete = select(SessionFormation).order_by(
        SessionFormation.date_session.desc(), SessionFormation.heure_debut
    )
    return [vers_session_resume(formation) for formation in db.exec(requete).all()]


@router.post(
    "/sessions",
    response_model=SessionResume,
    status_code=201,
    summary="Créer une session (la clé est générée et envoyée au superviseur)",
)
def creer_session(donnees: SessionCreation, db: Session = Depends(obtenir_db)):
    verifier_dates(donnees)
    superviseur = trouver_superviseur(db, donnees.superviseur_id)
    participants = trouver_participants(db, donnees.participant_ids)

    cle = generer_cle()
    while db.exec(select(SessionFormation).where(SessionFormation.cle == cle)).first():
        cle = generer_cle()

    formation = SessionFormation(
        cle=cle,
        titre=donnees.titre.strip(),
        lieu=donnees.lieu.strip(),
        date_session=donnees.date_session,
        date_fin=donnees.date_fin,
        heure_debut=donnees.heure_debut,
        heure_fin=donnees.heure_fin,
        superviseur=superviseur,
    )
    formation.presences = [Presence(participant=participant) for participant in participants]

    envoyer_cle(formation, superviseur)
    db.add(formation)
    db.commit()
    db.refresh(formation)
    return vers_session_resume(formation)


@router.put("/sessions/{session_id}", response_model=SessionResume, summary="Modifier une session")
def modifier_session(session_id: int, donnees: SessionModification, db: Session = Depends(obtenir_db)):
    formation = trouver_formation(db, session_id)
    if formation.etat == EtatSession.terminee:
        raise HTTPException(status_code=400, detail="La session est clôturée")
    verifier_dates(donnees)
    superviseur = trouver_superviseur(db, donnees.superviseur_id)
    change_superviseur = formation.superviseur_id != superviseur.id

    formation.titre = donnees.titre.strip()
    formation.lieu = donnees.lieu.strip()
    formation.date_session = donnees.date_session
    formation.date_fin = donnees.date_fin
    formation.heure_debut = donnees.heure_debut
    formation.heure_fin = donnees.heure_fin
    formation.superviseur = superviseur

    if change_superviseur:
        envoyer_cle(formation, superviseur)
    db.add(formation)
    db.commit()
    db.refresh(formation)
    return vers_session_resume(formation)


@router.post(
    "/sessions/{session_id}/inscriptions",
    response_model=SessionResume,
    summary="Inscrire des employés à une session",
)
def inscrire_participants(session_id: int, donnees: InscriptionsAjout, db: Session = Depends(obtenir_db)):
    formation = trouver_formation(db, session_id)
    if formation.etat == EtatSession.terminee:
        raise HTTPException(status_code=400, detail="La session est clôturée")
    deja_inscrits = {presence.participant_id for presence in formation.presences}
    for participant in trouver_participants(db, donnees.participant_ids):
        if participant.id not in deja_inscrits:
            formation.presences.append(Presence(participant=participant))
    db.add(formation)
    db.commit()
    db.refresh(formation)
    return vers_session_resume(formation)


@router.post(
    "/sessions/{session_id}/envoyer-cle",
    response_model=SessionResume,
    summary="Renvoyer la clé au superviseur",
)
def renvoyer_cle(session_id: int, db: Session = Depends(obtenir_db)):
    formation = trouver_formation(db, session_id)
    if formation.superviseur is None:
        raise HTTPException(status_code=400, detail="Aucun superviseur pour cette session")
    envoyer_cle(formation, formation.superviseur)
    return vers_session_resume(formation)