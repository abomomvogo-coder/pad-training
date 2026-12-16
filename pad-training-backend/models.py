"""Modèle de données de PAD Training : tables MySQL et schémas échangés avec l'application."""

import secrets
import uuid
from datetime import date, datetime, time
from enum import Enum

from sqlalchemy import Text, UniqueConstraint
from sqlmodel import Field, Relationship, SQLModel


# ---------------------------------------------------------------
# Énumérations
# ---------------------------------------------------------------

class StatutPresence(str, Enum):
    present = "present"  # RG-01 : présent pendant toute la session
    partiel = "partiel"  # RG-02 : partiellement présent
    absent = "absent"    # RG-03 : n'a jamais pris part à la session


class EtatSession(str, Enum):
    en_cours = "en_cours"
    terminee = "terminee"


class EtatRapport(str, Enum):
    non_redige = "non_redige"
    brouillon = "brouillon"
    finalise = "finalise"


class TypeDemande(str, Enum):
    justification = "justification"
    evaluation = "evaluation"


def generer_cle() -> str:
    """Clé de session : 8 chiffres séparés par un tiret, par exemple 4821-7365."""
    chiffres = "".join(secrets.choice("0123456789") for _ in range(8))
    return f"{chiffres[:4]}-{chiffres[4:]}"


# ---------------------------------------------------------------
# Tables
# ---------------------------------------------------------------

class Superviseur(SQLModel, table=True):
    id: int | None = Field(default=None, primary_key=True)
    nom: str = Field(max_length=100)
    prenom: str = Field(max_length=100)
    email: str = Field(max_length=255, unique=True)

    sessions: list["SessionFormation"] = Relationship(back_populates="superviseur")


class SessionFormation(SQLModel, table=True):
    id: int | None = Field(default=None, primary_key=True)
    cle: str = Field(max_length=9, unique=True, index=True)
    titre: str = Field(max_length=255)
    lieu: str = Field(default="", max_length=255)
    date_session: date
    date_fin: date | None = None
    heure_debut: time
    heure_fin: time
    etat: EtatSession = EtatSession.en_cours
    superviseur_id: int | None = Field(default=None, foreign_key="superviseur.id")

    superviseur: Superviseur | None = Relationship(back_populates="sessions")
    presences: list["Presence"] = Relationship(
        back_populates="session",
        sa_relationship_kwargs={"cascade": "all, delete-orphan"},
    )
    rapport: "Rapport" = Relationship(
        back_populates="session",
        sa_relationship_kwargs={"uselist": False, "cascade": "all, delete-orphan"},
    )


class Participant(SQLModel, table=True):
    id: int | None = Field(default=None, primary_key=True)
    nom: str = Field(max_length=100)
    prenom: str = Field(max_length=100)
    email: str = Field(max_length=255, unique=True)
    matricule: str = Field(max_length=50, unique=True)
    service: str = Field(default="", max_length=100)

    presences: list["Presence"] = Relationship(back_populates="participant")


class Presence(SQLModel, table=True):
    """L'inscription d'un employé à une session, avec son statut de présence."""

    __table_args__ = (UniqueConstraint("session_id", "participant_id"),)

    id: int | None = Field(default=None, primary_key=True)
    session_id: int | None = Field(default=None, foreign_key="sessionformation.id")
    participant_id: int | None = Field(default=None, foreign_key="participant.id")
    heure_arrivee: time | None = None
    heure_depart: time | None = None
    # None tant que le superviseur n'a pas renseigné la présence.
    statut: StatutPresence | None = None

    session: SessionFormation | None = Relationship(back_populates="presences")
    participant: Participant | None = Relationship(back_populates="presences")
    justification: "Justification" = Relationship(
        back_populates="presence",
        sa_relationship_kwargs={"uselist": False, "cascade": "all, delete-orphan"},
    )
    evaluation: "Evaluation" = Relationship(
        back_populates="presence",
        sa_relationship_kwargs={"uselist": False, "cascade": "all, delete-orphan"},
    )
    demandes: list["Demande"] = Relationship(
        back_populates="presence",
        sa_relationship_kwargs={"cascade": "all, delete-orphan"},
    )


class Justification(SQLModel, table=True):
    id: int | None = Field(default=None, primary_key=True)
    presence_id: int = Field(foreign_key="presence.id", unique=True)
    motif: str = Field(sa_type=Text)

    presence: Presence | None = Relationship(back_populates="justification")


class Evaluation(SQLModel, table=True):
    id: int | None = Field(default=None, primary_key=True)
    presence_id: int = Field(foreign_key="presence.id", unique=True)
    commentaire: str = Field(sa_type=Text)

    presence: Presence | None = Relationship(back_populates="evaluation")


class Demande(SQLModel, table=True):
    """Un lien personnel (justification ou évaluation) envoyé par mail à un participant."""

    __table_args__ = (UniqueConstraint("presence_id", "type"),)

    id: int | None = Field(default=None, primary_key=True)
    presence_id: int = Field(foreign_key="presence.id")
    type: TypeDemande
    jeton: uuid.UUID = Field(default_factory=uuid.uuid4, unique=True, index=True)
    date_envoi: datetime | None = None

    presence: Presence | None = Relationship(back_populates="demandes")


class Rapport(SQLModel, table=True):
    id: int | None = Field(default=None, primary_key=True)
    session_id: int = Field(foreign_key="sessionformation.id", unique=True)
    deroulement: str = Field(default="", sa_type=Text)
    points_forts: str = Field(default="", sa_type=Text)
    difficultes: str = Field(default="", sa_type=Text)
    recommandations: str = Field(default="", sa_type=Text)
    finalise: bool = False
    date_maj: datetime | None = None

    session: SessionFormation | None = Relationship(back_populates="rapport")


# ---------------------------------------------------------------
# Schémas : application mobile du superviseur
# ---------------------------------------------------------------

class SessionLecture(SQLModel):
    cle: str
    titre: str
    lieu: str
    date_session: date
    date_fin: date | None
    heure_debut: time
    heure_fin: time
    etat: EtatSession
    superviseur: str | None


class Bilan(SQLModel):
    titre: str
    etat: EtatSession
    inscrits: int
    presents: int
    partiels: int
    absents: int
    a_renseigner: int
    resume: str  # RG-04 : « 5 présents sur 6 »


class TableauBord(SQLModel):
    session: SessionLecture
    bilan: Bilan
    evaluables: int
    evaluations_recues: int
    a_justifier: int
    justifications_recues: int
    evaluations_en_attente: int
    justifications_en_attente: int
    rapport: EtatRapport


class ParticipantStatut(SQLModel):
    presence_id: int
    nom: str
    prenom: str
    matricule: str
    service: str
    statut: StatutPresence | None
    heure_arrivee: time | None = None  # BF-05
    heure_depart: time | None = None   # BF-05
    justifie: bool
    evalue: bool


class PresenceSaisie(SQLModel):
    presence_id: int
    statut: StatutPresence
    heure_arrivee: time | None = None
    heure_depart: time | None = None


class PresencesSaisie(SQLModel):
    statuts: list[PresenceSaisie] = Field(min_length=1)


class JustificationCreation(SQLModel):
    presence_id: int
    motif: str = Field(min_length=3, max_length=500)


class JustificationLecture(SQLModel):
    id: int
    presence_id: int
    nom: str
    prenom: str
    statut: StatutPresence | None
    motif: str


class EvaluationCreation(SQLModel):
    presence_id: int
    commentaire: str = Field(min_length=3, max_length=500)


class EvaluationLecture(SQLModel):
    id: int
    presence_id: int
    nom: str
    prenom: str
    commentaire: str


class EvaluationsResume(SQLModel):
    nombre: int
    evaluations: list[EvaluationLecture]


class DemandeLecture(SQLModel):
    presence_id: int
    nom: str
    prenom: str
    email: str
    statut: StatutPresence | None
    type: TypeDemande
    lien: str
    date_envoi: datetime | None


class RapportSaisie(SQLModel):
    deroulement: str = Field(default="", max_length=2000)
    points_forts: str = Field(default="", max_length=2000)
    difficultes: str = Field(default="", max_length=2000)
    recommandations: str = Field(default="", max_length=2000)
    finalise: bool = False


class RapportLecture(SQLModel):
    etat: EtatRapport
    deroulement: str
    points_forts: str
    difficultes: str
    recommandations: str
    date_maj: datetime | None


# ---------------------------------------------------------------
# Schémas : espace organisateur
# ---------------------------------------------------------------

class ParticipantCreation(SQLModel):
    nom: str = Field(min_length=1, max_length=100)
    prenom: str = Field(min_length=1, max_length=100)
    email: str = Field(max_length=255)
    matricule: str = Field(min_length=1, max_length=50)
    service: str = Field(default="", max_length=100)


class ParticipantLecture(SQLModel):
    id: int
    nom: str
    prenom: str
    email: str
    matricule: str
    service: str


class SuperviseurCreation(SQLModel):
    nom: str = Field(min_length=1, max_length=100)
    prenom: str = Field(min_length=1, max_length=100)
    email: str = Field(max_length=255)


class SuperviseurLecture(SQLModel):
    id: int
    nom: str
    prenom: str
    email: str


class SessionModification(SQLModel):
    titre: str = Field(min_length=1, max_length=255)
    lieu: str = Field(default="", max_length=255)
    date_session: date
    date_fin: date | None = None
    heure_debut: time
    heure_fin: time
    superviseur_id: int


class SessionCreation(SessionModification):
    participant_ids: list[int] = []


class InscriptionsAjout(SQLModel):
    participant_ids: list[int] = Field(min_length=1)


class ImportResultat(SQLModel):
    crees: int
    ignores: list[str]


class SessionResume(SQLModel):
    id: int
    cle: str
    titre: str
    lieu: str
    date_session: date
    date_fin: date | None
    heure_debut: time
    heure_fin: time
    etat: EtatSession
    superviseur: SuperviseurLecture | None
    inscrits: int
