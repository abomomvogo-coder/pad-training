# PAD Training

Application de supervision des sessions de formation du Port Autonome de Douala :
un backend **FastAPI + MySQL** et une application mobile **Flutter** pour le superviseur.

## Backend (`pad-training-backend`)

```bash
cd pad-training-backend
python -m venv venv
venv\Scripts\activate            # Windows (sous Linux/macOS : source venv/bin/activate)
pip install -r requirements.txt
copy .env.example .env           # puis remplir le .env
python database.py               # crée les tables dans MySQL
python seed.py                   # (facultatif) données de démonstration — EFFACE la base
uvicorn main:app --host 0.0.0.0 --port 8000 --reload
```

Documentation de l'API : http://localhost:8000/docs

Tests : `python test_api.py`. Ils tournent sur une base SQLite temporaire, n'envoient aucun mail
et ne touchent jamais à la base MySQL.

> Si les tables existaient déjà avec l'ancien modèle, il faut les recréer
> (`python seed.py`, ou supprimer puis recréer la base `pad_training`).

## Application mobile (`pad_training_mobile`)

```bash
cd pad_training_mobile
flutter pub get
flutter run --dart-define=API_URL=http://<IP-de-l-ordinateur>:8000/api/v1
```

L'adresse IP de l'ordinateur se trouve avec `ipconfig`. Le téléphone et l'ordinateur
doivent être sur le même réseau.

Clés de démonstration (après `seed.py`) : `4821-7365` (session déroulée, prête à être clôturée)
et `9154-2083` (session à renseigner).
