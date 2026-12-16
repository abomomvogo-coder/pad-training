from datetime import date, time
from sqlmodel import SQLModel, Field


class SessionFormation(SQLModel, table=True):
    id: int | None = Field(default=None, primary_key=True)
    cle: str = Field(unique=True)
    titre: str
    date_session: date
    heure_debut: time
    heure_fin: time
    etat: str = "en_cours"


class Participant(SQLModel, table=True):
    id: int | None = Field(default=None, primary_key=True)
    nom: str
    prenom: str
    email: str = Field(unique=True)
    matricule: str = Field(unique=True)


class Presence(SQLModel, table=True):
    id: int | None = Field(default=None, primary_key=True)
    session_id: int = Field(foreign_key="sessionformation.id")
    participant_id: int = Field(foreign_key="participant.id")
    heure_arrivee: time | None = None
    heure_depart: time | None = None
    statut: str = "absent"


class Justification(SQLModel, table=True):
    id: int | None = Field(default=None, primary_key=True)
    presence_id: int = Field(foreign_key="presence.id")
    motif: str


class Evaluation(SQLModel, table=True):
    id: int | None = Field(default=None, primary_key=True)
    presence_id: int = Field(foreign_key="presence.id")
    note: int
    commentaire: str


class JustificationCreation(SQLModel):
    presence_id: int
    motif: str


class EvaluationCreation(SQLModel):
    presence_id: int
    note: int = Field(ge=1, le=5)
    commentaire: str


class ConnexionEvenement(SQLModel):
    matricule: str
    evenement: str
    heure: time