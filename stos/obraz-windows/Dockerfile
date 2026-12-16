# 16.12.2026: warstwa "wyglad Windows" na obrazach pulpitow (zob. wyglad-windows/).
# Dodaje pasek docklike i xfce4-panel-profiles oraz ustawia nazwe konta abc na login z TITLE (menu Start).
# Budowa: stos/obraz-windows/zbuduj.sh  (buduje :2, :3 i :2-zosia; stare obrazy zostaja jako <tag>-przed-windows)
ARG BASE=selkies-qgis:2
FROM ${BASE}
RUN apt-get update && \
    DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends xfce4-docklike-plugin xfce4-panel-profiles && \
    apt-get clean && rm -rf /var/lib/apt/lists/* /tmp/* /var/tmp/* && \
    test -f /usr/lib/x86_64-linux-gnu/xfce4/panel/plugins/libdocklike.so && command -v xfce4-panel-profiles
COPY 50-gard-nazwa-konta /custom-cont-init.d/50-gard-nazwa-konta
RUN chmod 755 /custom-cont-init.d/50-gard-nazwa-konta
LABEL gard.warstwa="wyglad-windows"
