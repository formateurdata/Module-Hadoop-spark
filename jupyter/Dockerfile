# JupyterLab dans le cluster, pour les étudiants qui n'installent pas Python sur leur machine.
# Les bibliothèques sont celles des groupes tp et jupyter de pyproject.toml, aux versions de
# uv.lock. Contexte de construction : la racine du module (voir .dockerignore).
FROM ghcr.io/astral-sh/uv:0.13.6-python3.13-trixie-slim

# socat relaie les ports localhost vers les conteneurs du cluster (voir demarrer.sh)
RUN apt-get update \
    && apt-get install -y --no-install-recommends socat \
    && rm -rf /var/lib/apt/lists/*

# CLI Docker et Compose : la fonction cluster() des notebooks lance docker compose exec client
COPY --from=docker:29.10.1-cli /usr/local/bin/docker /usr/local/bin/docker
COPY --from=docker:29.10.1-cli /usr/local/libexec/docker/cli-plugins/docker-compose \
     /usr/local/libexec/docker/cli-plugins/docker-compose

# Environnement hors de /cours : le .venv de la machine hôte y est monté et ne sert pas ici
ENV UV_PROJECT_ENVIRONMENT=/opt/venv \
    UV_LINK_MODE=copy \
    PATH=/opt/venv/bin:$PATH
COPY pyproject.toml uv.lock /opt/projet/
RUN cd /opt/projet \
    && uv sync --frozen --no-install-project --no-default-groups --group tp --group jupyter \
    && uv cache clean

COPY jupyter/demarrer.sh /usr/local/bin/demarrer.sh
WORKDIR /cours
EXPOSE 8888
ENTRYPOINT ["/usr/local/bin/demarrer.sh"]
