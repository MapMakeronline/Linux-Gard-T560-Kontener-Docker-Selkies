# 14.12.2026: selkies-qgis:2-zosia = selkies-qgis:2 + male pakiety dla panelu Zosia (TYLKO jeden pulpit)
# budowa: cd /srv/gard/stacks/selkies/obraz-zosia && docker build -t selkies-qgis:2-zosia .
# powrot: w docker-compose.yml w sekcji danego pulpitu wrocic do image: selkies-qgis:2 i: docker compose up -d --no-deps <pulpit>
FROM selkies-qgis:2
RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends sox libsox-fmt-pulse mpg123 python3-xlib python3-venv && apt-get clean && rm -rf /var/lib/apt/lists/* /tmp/* /var/tmp/* && command -v rec mpg123 && python3 -c "import Xlib"
