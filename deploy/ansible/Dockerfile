FROM python:3.13.18-slim-trixie
RUN apt-get update \
 && apt-get install -y --no-install-recommends openssh-client rsync \
 && rm -rf /var/lib/apt/lists/* \
 && pip install --no-cache-dir ansible-core==2.22.0
COPY requirements.yml /opt/ansible/requirements.yml
ENV ANSIBLE_COLLECTIONS_PATH=/opt/ansible/collections \
    ANSIBLE_ROLES_PATH=/opt/ansible/roles
RUN ansible-galaxy collection install -r /opt/ansible/requirements.yml \
 && ansible-galaxy role install -r /opt/ansible/requirements.yml
ARG DEPLOY_UID=1000
ARG DEPLOY_GID=1000
RUN groupadd -g $DEPLOY_GID deploy \
 && useradd -u $DEPLOY_UID -g $DEPLOY_GID -M -d /work/.cache deploy
