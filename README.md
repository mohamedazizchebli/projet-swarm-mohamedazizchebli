<img width="1837" height="940" alt="image" src="https://github.com/user-attachments/assets/146c05e6-4561-4a26-8848-ba66b221d65e" /># Projet Docker Swarm : monapp en haute disponibilité

**Vidéo de démonstration : https://drive.google.com/file/d/11ESm-pGzov_nt6ZdqCFsU6Ti9nv06tkq/view?usp=sharing

Auteurs : Mohamed aziz chebli 

## Architecture

Cluster Swarm de 3 nœuds (3 VM VirtualBox) :

| Nœud | Rôle | Adresse | Ressources |
|---|---|---|---|
| manager1 | manager (Leader) | 192.168.56.10 | 1 vCPU, 1,5 Go RAM |
| worker1 | worker, étiquette `db=true` | 192.168.56.11 | 1 vCPU, 1,5 Go RAM |
| worker2 | worker | 192.168.56.12 | 1 vCPU, 1,5 Go RAM |

Services : `web` (nginx, 2 répliques, port 8080), `app` (Flask, 3 répliques), `redis` (1 réplique sur le nœud `db=true`, volume + secret), `registry` (registry:2 sur le manager, port 5000).
Réseaux : `frontnet` (web et app) et `backnet` (app et redis, overlay chiffré).

## Écarts par rapport à la piste par défaut

- VM en Ubuntu 25.04 Desktop (et non Server 24.04), clonées avant le `swarm init`, avec de nouvelles adresses MAC.
- Adresse IP fixe de la carte 2 configurée avec `nmcli` (et non netplan).
- Aucun SSH n'est installé sur les VM : les commandes sont tapées dans chaque VM.

## Prérequis

- 3 VM Ubuntu avec 2 cartes réseau : carte 1 en NAT, carte 2 en « Réseau privé hôte ».
- Adresses fixes sur la carte 2 : `192.168.56.10`, `.11` et `.12`, avec un nom différent par VM (`hostnamectl set-hostname`).
- Pare-feu `ufw` désactivé (ports Swarm : 2377/tcp, 7946/tcp+udp, 4789/udp).

## Mise en place, dans l'ordre

1. **Sur chaque VM** : installer Docker.
   ```bash
   ./scripts/install-node.sh
   ```
   Se déconnecter puis se reconnecter.

2. **Sur manager1** : créer le cluster.
   ```bash
   ./scripts/init-cluster.sh 192.168.56.10
   ```
   Le script affiche une commande `docker swarm join ...` : la taper sur worker1 et worker2 (étape manuelle, les workers sont d'autres machines). Puis, sur manager1 :
   ```bash
   docker node update --label-add db=true worker1
   ```

3. **Sur manager1** : construire, pousser, créer le secret et déployer. Le mot de passe est lu dans la variable `REDIS_PASSWORD` : il n'est écrit dans aucun fichier du dépôt.
   ```bash
   REDIS_PASSWORD=$(openssl rand -base64 24) ./scripts/deploy.sh
   ```
   Le script crée le registry, construit et pousse `127.0.0.1:5000/monapp:2.1`, crée le secret `redis_password`, puis lance `docker stack deploy`. La stack se déploie ensuite seule avec :
   ```bash
   docker stack deploy -c docker-stack.yml monapp
   ```

## Vérifications

```bash
docker node ls                       # 3 nœuds Ready / Active, un Leader
docker stack services monapp         # app 3/3, web 2/2, redis 1/1
curl http://192.168.56.10:8080       # aussi sur .11 et .12 (routing mesh)
docker network inspect monapp_backnet | grep encrypted
```

Test du compteur : `docker stack rm monapp`, attendre 20 s, relancer `docker stack deploy -c docker-stack.yml monapp`. Le compteur continue, car le volume `compteur-data` reste sur worker1.

## Mesure de disponibilité et mises à jour

```bash
./scripts/mesure.sh http://192.168.56.10:8080 preuves/ma-mesure.log   # Ctrl+C affiche le bilan
```

Version 2.1 (saine) : modifier le message dans `app/app.py`, puis
```bash
docker build -t 127.0.0.1:5000/monapp:2.1 --build-arg APP_VERSION=2.1 app/
docker push 127.0.0.1:5000/monapp:2.1
docker service update --image 127.0.0.1:5000/monapp:2.1 monapp_app
```

Version 2.2 défaillante (`/health` renvoie 500) : même chose avec `--build-arg APP_VERSION=2.2 --build-arg FAIL_HEALTH=1`. Swarm revient seul à la 2.1 (`rollback_completed`).

Test `stop-first` : `docker service update --update-order stop-first monapp_app`. Cette commande modifie le service en direct mais pas le fichier ; `docker stack deploy` rétablit `start-first`.

## Preuves

Le dossier `preuves/` contient les sorties et les logs de chaque lot (`lot1-` à `lot6-`) et le test du compteur (`recevabilite-compteur.txt`).

## Nettoyage

```bash
docker stack rm monapp
docker service rm registry
docker secret rm redis_password
docker swarm leave --force     # sur chaque nœud
```
