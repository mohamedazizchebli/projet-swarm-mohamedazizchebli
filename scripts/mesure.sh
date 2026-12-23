#!/bin/bash
# Interroge l'application toutes les 0,2 s et affiche le bilan à l'arrêt (Ctrl+C).
URL="${1:-http://192.168.56.10:8080}"
LOG="${2:-mesure.log}"
: > "$LOG"
total=0
erreurs=0

bilan() {
  echo
  echo "Requêtes en erreur / total : $erreurs / $total" | tee -a "$LOG"
  exit 0
}
trap bilan INT

while true; do
  code=$(curl -s -o /dev/null -m 2 -w "%{http_code}" "$URL")
  total=$((total + 1))
  [ "$code" != "200" ] && erreurs=$((erreurs + 1))
  echo "$(date +%H:%M:%S) $code" | tee -a "$LOG"
  sleep 0.2
done
