# Built for linux/arm64 to match the cluster. CI builds it natively on an
# arm64 runner rather than cross-building under QEMU.
FROM python:3.15-slim-bookworm@sha256:d774b04182cb28e408cc2857045ca7de23fcd4e813e901ea7c7038c0f43c8017
ARG POSTGRES_VERSION=17
ENV WORKDIR="/opt/backup"

# https://linuxcapable.com/how-to-install-postgresql-16-on-ubuntu-linux/
RUN apt-get update && apt-get install -y curl gpg lsb-release
RUN curl -fSsL https://www.postgresql.org/media/keys/ACCC4CF8.asc | gpg --dearmor | tee /usr/share/keyrings/postgresql.gpg > /dev/null
RUN echo deb [arch=amd64,arm64,ppc64el signed-by=/usr/share/keyrings/postgresql.gpg] http://apt.postgresql.org/pub/repos/apt/ $(lsb_release -cs)-pgdg main | tee /etc/apt/sources.list.d/postgresql.list

RUN apt-get update && apt-get install -y postgresql-client-${POSTGRES_VERSION}

# Remove the apt-repo-setup helpers (only needed to add the pgdg repo above)
RUN apt-get remove -y curl gpg lsb-release && apt-get autoremove -y

COPY requirements.txt /opt/requirements.txt
RUN pip install -r /opt/requirements.txt
RUN rm /opt/requirements.txt

# Setup cronfiles
COPY ./files/backup.sh "${WORKDIR}/backup.sh"
COPY ./files/upload.py "${WORKDIR}/upload.py"
COPY ./files/sqlite_backup.py "${WORKDIR}/sqlite_backup.py"
RUN chmod +x "${WORKDIR}/backup.sh" "${WORKDIR}/upload.py" "${WORKDIR}/sqlite_backup.py"

CMD ["/opt/backup/backup.sh", ">>", "/var/log/backup.log",  "2>&1"]
