from datetime import datetime

from fastapi import APIRouter, Depends, HTTPException
from fastapi.responses import Response
from fpdf import FPDF
from sqlmodel import Session

from database import obtenir_db
from models import SessionFormation, Rapport, EtatRapport, StatutPresence, RapportSaisie, RapportLecture
from services import CleSession, trouver_session, calculer_bilan

router = APIRouter(prefix="/sessions", tags=["Rapport"])

MARINE = (11, 60, 93)
GRIS = (95, 108, 118)
FOND = (238, 244, 248)

LIBELLES_STATUT = {
    StatutPresence.present: "Présent",
    StatutPresence.partiel: "Partiel",
    StatutPresence.absent: "Absent",
    None: "Non renseigné",
}


def vers_rapport_lecture(rapport: Rapport | None) -> RapportLecture:
    if rapport is None:
        return RapportLecture(
            etat=EtatRapport.non_redige,
            deroulement="",
            points_forts="",
            difficultes="",
            recommandations="",
            date_maj=None,
        )
    return RapportLecture(
        etat=EtatRapport.finalise if rapport.finalise else EtatRapport.brouillon,
        deroulement=rapport.deroulement,
        points_forts=rapport.points_forts,
        difficultes=rapport.difficultes,
        recommandations=rapport.recommandations,
        date_maj=rapport.date_maj,
    )


@router.get("/{cle}/rapport", response_model=RapportLecture, summary="Lire le rapport de la session")
def lire_rapport(cle: CleSession, db: Session = Depends(obtenir_db)):
    formation = trouver_session(db, cle)
    return vers_rapport_lecture(formation.rapport)


@router.put(
    "/{cle}/rapport",
    response_model=RapportLecture,
    summary="Enregistrer le rapport (brouillon ou version finale)",
)
def enregistrer_rapport(cle: CleSession, donnees: RapportSaisie, db: Session = Depends(obtenir_db)):
    formation = trouver_session(db, cle)
    if donnees.finalise and not donnees.deroulement.strip():
        raise HTTPException(status_code=400, detail="Le déroulement de la session est obligatoire")

    rapport = formation.rapport or Rapport(session_id=formation.id)
    rapport.deroulement = donnees.deroulement.strip()
    rapport.points_forts = donnees.points_forts.strip()
    rapport.difficultes = donnees.difficultes.strip()
    rapport.recommandations = donnees.recommandations.strip()
    rapport.finalise = donnees.finalise
    rapport.date_maj = datetime.now().astimezone()
    db.add(rapport)
    db.commit()
    db.refresh(rapport)
    return vers_rapport_lecture(rapport)


# ---------------------------------------------------------------
# Rapport PDF à télécharger
# ---------------------------------------------------------------

def texte_pdf(texte: str) -> str:
    """Les polices de base du PDF ne connaissent que les caractères latins simples."""
    remplacements = {"’": "'", "‘": "'", "“": '"', "”": '"', "–": "-", "—": "-", "œ": "oe", "Œ": "OE", "…": "..."}
    for ancien, nouveau in remplacements.items():
        texte = texte.replace(ancien, nouveau)
    return texte.encode("latin-1", "replace").decode("latin-1")


class DocumentPdf(FPDF):
    def header(self):
        self.set_fill_color(*MARINE)
        self.rect(0, 0, 210, 22, "F")
        self.set_xy(15, 7)
        self.set_text_color(255, 255, 255)
        self.set_font("Helvetica", "B", 13)
        self.cell(0, 8, texte_pdf("PAD Training – Port Autonome de Douala"))
        self.ln(20)

    def footer(self):
        self.set_y(-14)
        self.set_text_color(*GRIS)
        self.set_font("Helvetica", "", 8)
        genere = datetime.now().strftime("%d/%m/%Y à %H:%M")
        self.cell(0, 8, texte_pdf(f"Document généré le {genere}"), align="L")
        self.cell(0, 8, f"Page {self.page_no()}/{{nb}}", align="R")

    def titre_section(self, titre: str):
        self.ln(4)
        self.set_text_color(*MARINE)
        self.set_font("Helvetica", "B", 12)
        self.cell(0, 8, texte_pdf(titre), new_x="LMARGIN", new_y="NEXT")
        self.set_draw_color(*MARINE)
        self.line(15, self.get_y(), 195, self.get_y())
        self.ln(2)

    def ligne_info(self, libelle: str, valeur: str):
        self.set_text_color(*GRIS)
        self.set_font("Helvetica", "", 10)
        self.cell(45, 7, texte_pdf(libelle))
        self.set_text_color(30, 42, 51)
        self.set_font("Helvetica", "B", 10)
        self.multi_cell(0, 7, texte_pdf(valeur), new_x="LMARGIN", new_y="NEXT")

    def paragraphe(self, titre: str, texte: str):
        self.set_text_color(30, 42, 51)
        self.set_font("Helvetica", "B", 10)
        self.cell(0, 7, texte_pdf(titre), new_x="LMARGIN", new_y="NEXT")
        self.set_font("Helvetica", "", 10)
        self.multi_cell(0, 6, texte_pdf(texte or "—"), new_x="LMARGIN", new_y="NEXT")
        self.ln(2)


def periode(formation: SessionFormation) -> str:
    debut = formation.date_session.strftime("%d/%m/%Y")
    if formation.date_fin and formation.date_fin != formation.date_session:
        return f"Du {debut} au {formation.date_fin.strftime('%d/%m/%Y')}"
    return debut


def construire_pdf(formation: SessionFormation) -> bytes:
    bilan = calculer_bilan(formation)
    rapport = vers_rapport_lecture(formation.rapport)
    superviseur = formation.superviseur

    pdf = DocumentPdf()
    pdf.set_margins(15, 15, 15)
    pdf.set_auto_page_break(True, margin=18)
    pdf.add_page()

    pdf.set_text_color(*MARINE)
    pdf.set_font("Helvetica", "B", 18)
    pdf.cell(0, 10, texte_pdf("Rapport de session"), new_x="LMARGIN", new_y="NEXT")
    pdf.set_text_color(30, 42, 51)
    pdf.set_font("Helvetica", "", 13)
    pdf.multi_cell(0, 7, texte_pdf(formation.titre), new_x="LMARGIN", new_y="NEXT")
    if rapport.etat != EtatRapport.finalise:
        pdf.set_text_color(200, 120, 0)
        pdf.set_font("Helvetica", "B", 10)
        pdf.cell(0, 7, texte_pdf("Version provisoire (rapport non finalisé)"), new_x="LMARGIN", new_y="NEXT")

    pdf.titre_section("1. Informations")
    pdf.ligne_info("Date", periode(formation))
    pdf.ligne_info(
        "Horaires", f"{formation.heure_debut.strftime('%H:%M')} – {formation.heure_fin.strftime('%H:%M')}"
    )
    pdf.ligne_info("Lieu", formation.lieu or "—")
    pdf.ligne_info("Superviseur", f"{superviseur.prenom} {superviseur.nom}" if superviseur else "—")
    pdf.ligne_info("État", "Terminée" if formation.etat.value == "terminee" else "En cours")

    pdf.titre_section("2. Bilan de présence")
    taux = round(100 * bilan.presents / bilan.inscrits) if bilan.inscrits else 0
    pdf.set_fill_color(*FOND)
    pdf.set_text_color(30, 42, 51)
    pdf.set_font("Helvetica", "B", 10)
    largeur = 180 / 4
    for libelle in ["Inscrits", "Présents", "Partiels", "Absents"]:
        pdf.cell(largeur, 7, texte_pdf(libelle), border=1, align="C", fill=True)
    pdf.ln()
    pdf.set_font("Helvetica", "", 11)
    for valeur in [bilan.inscrits, bilan.presents, bilan.partiels, bilan.absents]:
        pdf.cell(largeur, 9, str(valeur), border=1, align="C")
    pdf.ln(11)
    pdf.set_font("Helvetica", "B", 10)
    pdf.cell(0, 7, texte_pdf(f"{bilan.resume} ({taux} %)"), new_x="LMARGIN", new_y="NEXT")

    pdf.titre_section("3. Liste des participants")
    colonnes = [("Matricule", 25), ("Nom et prénom", 60), ("Service", 35), ("Statut", 30), ("Réponse", 30)]
    pdf.set_font("Helvetica", "B", 9)
    pdf.set_fill_color(*FOND)
    for libelle, taille in colonnes:
        pdf.cell(taille, 7, texte_pdf(libelle), border=1, fill=True)
    pdf.ln()
    pdf.set_font("Helvetica", "", 9)
    presences = sorted(formation.presences, key=lambda p: (p.participant.nom, p.participant.prenom))
    for presence in presences:
        participant = presence.participant
        if presence.statut in (StatutPresence.partiel, StatutPresence.absent):
            reponse = "Justifié" if presence.justification else "Non justifié"
        elif presence.statut == StatutPresence.present:
            reponse = "Évalué" if presence.evaluation else "—"
        else:
            reponse = "—"
        valeurs = [
            participant.matricule,
            f"{participant.nom} {participant.prenom}",
            participant.service or "—",
            LIBELLES_STATUT[presence.statut],
            reponse,
        ]
        for (_, taille), valeur in zip(colonnes, valeurs):
            pdf.cell(taille, 7, texte_pdf(valeur)[:40], border=1)
        pdf.ln()

    pdf.titre_section("4. Rapport du superviseur")
    pdf.paragraphe("Déroulement de la session", rapport.deroulement)
    pdf.paragraphe("Points forts", rapport.points_forts)
    pdf.paragraphe("Difficultés rencontrées", rapport.difficultes)
    pdf.paragraphe("Recommandations", rapport.recommandations)

    pdf.titre_section("5. Justifications reçues")
    justifications = [p for p in presences if p.justification is not None]
    if not justifications:
        pdf.paragraphe("Aucune justification reçue", "")
    for presence in justifications:
        nom = f"{presence.participant.prenom} {presence.participant.nom} ({LIBELLES_STATUT[presence.statut]})"
        pdf.paragraphe(nom, presence.justification.motif)

    pdf.titre_section("6. Commentaires des participants")
    evaluations = [p for p in presences if p.evaluation is not None]
    if not evaluations:
        pdf.paragraphe("Aucun commentaire reçu", "")
    for presence in evaluations:
        pdf.paragraphe(f"{presence.participant.prenom} {presence.participant.nom}", presence.evaluation.commentaire)

    return bytes(pdf.output())


@router.get(
    "/{cle}/rapport/pdf",
    summary="Télécharger le rapport complet de la session (PDF)",
    response_class=Response,
)
def telecharger_rapport(cle: CleSession, db: Session = Depends(obtenir_db)):
    formation = trouver_session(db, cle)
    contenu = construire_pdf(formation)
    nom_fichier = f"rapport-session-{formation.date_session.isoformat()}.pdf"
    return Response(
        content=contenu,
        media_type="application/pdf",
        headers={"Content-Disposition": f'attachment; filename="{nom_fichier}"'},
    )