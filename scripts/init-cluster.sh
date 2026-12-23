#!/bin/bash
# À lancer sur manager1 : ./scripts/init-cluster.sh 192.168.56.10
set -e
ADDR="${1:-192.168.56.10}"

docker swarm init --advertise-addr "$ADDR"
echo
echo "Sur worker1 et worker2, lancez cette commande :"
docker swarm join-token worker
echo
echo "Puis, de retour sur manager1 :"
echo "  docker node update --label-add db=true worker1"
