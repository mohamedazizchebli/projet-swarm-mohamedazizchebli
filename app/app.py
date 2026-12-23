import os
import socket
import redis
from flask import Flask

app = Flask(__name__)
VERSION = os.getenv("APP_VERSION", "inconnue")
FAIL_HEALTH = os.getenv("FAIL_HEALTH", "0") == "1"


def lire_mot_de_passe():
    """Lit le mot de passe Redis dans le fichier du secret Swarm."""
    chemin = os.getenv("REDIS_PASSWORD_FILE")
    if chemin and os.path.exists(chemin):
        with open(chemin) as f:
            return f.read().strip()
    return None


base = redis.Redis(host=os.getenv("REDIS_HOST", "redis"), port=6379,
                   password=lire_mot_de_passe(), socket_connect_timeout=2)


@app.route("/")
def index():
    try:
        n = base.incr("visites")
    except redis.exceptions.ConnectionError:
        return f"Conteneur {socket.gethostname()} : base Redis injoignable\n", 503
    return f"Salut depuis le conteneur {socket.gethostname()} (version {VERSION}) - visites : {n}\n"


@app.route("/health")
def health():
    if FAIL_HEALTH:
        return "KO\n", 500
    return "OK\n"


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000)
