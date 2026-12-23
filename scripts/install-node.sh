#!/bin/bash
# Installe Docker sur une VM Ubuntu vide. À lancer sur chaque nœud.
set -e
curl -fsSL https://get.docker.com | sudo sh
sudo usermod -aG docker "$USER"
sudo ufw disable || true
echo "Docker installé. Déconnectez-vous puis reconnectez-vous pour utiliser docker sans sudo."
