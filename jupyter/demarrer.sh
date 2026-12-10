#!/usr/bin/env bash
# Lance JupyterLab. Les notebooks visent localhost, comme sur la machine de l'étudiant :
# chaque port est relayé vers le conteneur qui le sert.
set -euo pipefail

relayer() {
  socat "TCP-LISTEN:$1,bind=127.0.0.1,fork,reuseaddr" "TCP:$2:$1" &
}
relayer 15002 client   # Spark Connect
relayer 4040  client   # interface du serveur Spark Connect
relayer 8080  master   # master Spark
relayer 8088  master   # ResourceManager
relayer 9870  master   # NameNode
relayer 19888 master   # historique MapReduce

# Jeton aléatoire à chaque démarrage : ce conteneur pilote Docker sur la machine, un jeton connu
# de tous le donnerait à n'importe quel programme qui joint le port 8888.
JUPYTER_TOKEN="${JUPYTER_TOKEN:-$(python -c 'import secrets; print(secrets.token_hex(24))')}"
echo "JupyterLab : http://localhost:8888/lab?token=${JUPYTER_TOKEN}"

# allow_remote_access=False : Jupyter refuse une requête dont l'en-tête Host n'est ni localhost
# ni 127.0.0.1, ce qui bloque une page web qui viserait le port 8888 par DNS rebinding.
exec jupyter lab \
  --ip=0.0.0.0 --port=8888 --no-browser --allow-root \
  --ServerApp.root_dir=/cours \
  --ServerApp.allow_remote_access=False \
  --IdentityProvider.token="${JUPYTER_TOKEN}"
