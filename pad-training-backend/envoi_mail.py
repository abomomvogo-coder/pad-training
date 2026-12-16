import os
import smtplib
from email.message import EmailMessage


class EnvoiMailErreur(Exception):
    """Le serveur de mail a refusé ou n'a pas répondu."""


def envoyer_mail(destinataire: str, sujet: str, texte: str) -> None:
    """Envoie un mail avec les réglages SMTP du fichier .env."""
    hote = os.getenv("SMTP_HOTE", "")
    port = int(os.getenv("SMTP_PORT", "587"))
    utilisateur = os.getenv("SMTP_UTILISATEUR", "")
    mot_de_passe = os.getenv("SMTP_MOT_DE_PASSE", "")

    # Pendant les tests : tous les mails partent vers une seule adresse (la tienne).
    redirection = os.getenv("MAIL_TEST", "")
    if redirection:
        texte = f"[Test – destinataire réel : {destinataire}]\n\n{texte}"
        destinataire = redirection

    # Sans serveur SMTP configuré, on affiche le mail dans le terminal.
    if not hote:
        print(f"\n--- MAIL (non envoyé) à {destinataire} ---\n{sujet}\n\n{texte}\n---\n")
        return

    message = EmailMessage()
    message["From"] = utilisateur
    message["To"] = destinataire
    message["Subject"] = sujet
    message.set_content(texte)

    try:
        with smtplib.SMTP(hote, port, timeout=20) as serveur:
            serveur.starttls()
            serveur.login(utilisateur, mot_de_passe)
            serveur.send_message(message)
    except (smtplib.SMTPException, OSError) as erreur:
        raise EnvoiMailErreur(str(erreur)) from erreur