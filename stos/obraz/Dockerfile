# 07.12.2026: selkies-qgis:3 = selkies-qgis:2 + QGIS 3.44 LTR z qgis.org (ta sama wersja co na hoscie)
# budowa: cd /srv/gard/stacks/selkies/obraz && docker build -t selkies-qgis:3 .
# powrot: w docker-compose.yml wrocic do image: selkies-qgis:2
FROM selkies-qgis:2
COPY qgis-archive-keyring.gpg /etc/apt/keyrings/qgis-archive-keyring.gpg
RUN . /etc/os-release && \
    printf "Types: deb\nURIs: https://qgis.org/ubuntu-ltr\nSuites: %s\nArchitectures: amd64\nComponents: main\nSigned-By: /etc/apt/keyrings/qgis-archive-keyring.gpg\n" "$VERSION_CODENAME" > /etc/apt/sources.list.d/qgis.sources && \
    printf "Package: *\nPin: origin qgis.org\nPin-Priority: 900\n" > /etc/apt/preferences.d/qgis && \
    apt-get update && \
    DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends qgis qgis-plugin-grass python3-qgis qgis-providers && \
    DEBIAN_FRONTEND=noninteractive apt-get autoremove -y --purge && \
    apt-get clean && rm -rf /var/lib/apt/lists/* /tmp/* /var/tmp/* && \
    qgis --version 2>/dev/null | grep -q "QGIS 3.44"
