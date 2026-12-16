import os
from datetime import date, time

from sqlmodel import SQLModel, Session

from database import engine
from models import SessionFormation, Participant, Presence, StatutPresence, Superviseur

# Clés fixes pour pouvoir tester facilement (en vrai, elles sont générées toutes seules)
CLE_SESSION_1 = "4821-7365"
CLE_SESSION_2 = "9154-2083"


def reinitialiser_base():
    SQLModel.metadata.drop_all(engine)
    SQLModel.metadata.create_all(engine)


def remplir():
    with Session(engine) as db:
        # Pour les tests : le superviseur et Rose utilisent l'adresse EMAIL_DEMO du .env (ta vraie adresse).
        email_demo = os.getenv("EMAIL_DEMO", "")
        superviseur = Superviseur(
            nom="Nkotto",
            prenom="Alain",
            email=email_demo or "alain.nkotto@pad.cm",
        )

        jean = Participant(nom="Mbarga", prenom="Jean", email="jean.mbarga@pad.cm", matricule="PAD001", service="DSI")
        awa = Participant(nom="Bello", prenom="Awa", email="awa.bello@pad.cm", matricule="PAD002", service="DRH")
        paul = Participant(nom="Ngono", prenom="Paul", email="paul.ngono@pad.cm", matricule="PAD003", service="DEX")
        rose = Participant(
            nom="Ekane", prenom="Rose", email=email_demo or "rose.ekane@pad.cm", matricule="PAD004", service="DCAF"
        )
        claire = Participant(nom="Mvondo", prenom="Claire", email="claire.mvondo@pad.cm", matricule="PAD005", service="DSI")
        eric = Participant(nom="Mfoumou", prenom="Éric", email="eric.mfoumou@pad.cm", matricule="PAD006", service="DAG")

        # Session 1 : déjà déroulée, les présences sont renseignées
        formation_1 = SessionFormation(
            cle=CLE_SESSION_1,
            titre="Sécurité informatique",
            lieu="Salle de formation – DSI",
            date_session=date(2026, 12, 7),
            heure_debut=time(9, 0),
            heure_fin=time(11, 0),
            superviseur=superviseur,
        )
        formation_1.presences = [
            Presence(participant=jean, statut=StatutPresence.present),
            Presence(participant=awa, statut=StatutPresence.present),
            Presence(participant=paul, statut=StatutPresence.partiel),
            Presence(participant=rose, statut=StatutPresence.absent),
            Presence(participant=claire, statut=StatutPresence.present),
            Presence(participant=eric, statut=StatutPresence.present),
        ]

        # Session 2 : sur deux jours, rien n'est encore renseigné
        formation_2 = SessionFormation(
            cle=CLE_SESSION_2,
            titre="Gestion des conteneurs",
            lieu="Salle de conférence – Direction générale",
            date_session=date(2026, 12, 16),
            date_fin=date(2026, 12, 17),
            heure_debut=time(9, 0),
            heure_fin=time(12, 0),
            superviseur=superviseur,
        )
        formation_2.presences = [Presence(participant=p) for p in [jean, awa, paul, rose, claire, eric]]

        db.add_all([formation_1, formation_2])
        db.commit()


if __name__ == "__main__":
    reinitialiser_base()
    remplir()
    print("Données ajoutées dans MySQL !")
    print(f"Clé session 1 : {CLE_SESSION_1}")
    print(f"Clé session 2 : {CLE_SESSION_2}")