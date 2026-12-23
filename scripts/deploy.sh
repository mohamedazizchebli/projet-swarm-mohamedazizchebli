#!/bin/bash
# Construit l'image, la pousse dans le registry, crée le secret, déploie la stack.
# À lancer sur manager1, depuis la racine du projet : ./scripts/deploy.sh
set -e
VERSION="${1:-2.1}"
REGISTRY="127.0.0.1:5000"

# 1. Registry (créé une seule fois)
if ! docker service ls --format '{{.Name}}' | grep -qx registry; then
  docker service create --name registry --publish published=5000,target=5000 \
    --constraint node.role==manager \
    --mount type=volume,src=registry-data,dst=/var/lib/registry \
    registry:2
  sleep 10
fi

# 2. Build et push de l'image
docker build -t "$REGISTRY/monapp:$VERSION" --build-arg APP_VERSION="$VERSION" app/
docker push "$REGISTRY/monapp:$VERSION"

# 3. Secret : le mot de passe vient de la variable REDIS_PASSWORD, jamais d'un fichier
if ! docker secret ls --format '{{.Name}}' | grep -qx redis_password; then
  : "${REDIS_PASSWORD:?Définissez REDIS_PASSWORD avant de lancer le script}"
  printf '%s' "$REDIS_PASSWORD" | docker secret create redis_password -
fi

# 4. Déploiement
docker stack deploy -c docker-stack.yml monapp
docker stack services monapp
