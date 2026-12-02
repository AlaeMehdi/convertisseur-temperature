# Image d'exécution de l'application Streamlit (convertisseur de températures)
FROM python:3.12-slim

# Pas de fichiers .pyc, logs affichés immédiatement
ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

WORKDIR /app

# Seule dépendance utile à l'exécution : streamlit (pytest n'est pas installé)
RUN pip install --no-cache-dir "streamlit>=1.40"

# Seuls les deux fichiers de l'application sont copiés (pas les tests)
COPY app.py conversions.py ./

EXPOSE 8501

# Mode headless, accessible depuis l'extérieur du conteneur
CMD ["streamlit", "run", "app.py", "--server.port=8501", "--server.address=0.0.0.0", "--server.headless=true"]
