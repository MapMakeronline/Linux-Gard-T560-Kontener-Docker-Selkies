#!/bin/bash
# 4.12.2026: pulpity Selkies (webtop + QGIS) dla kont Linuksa; wejscie https://linux.example.com (Caddy + Authentik forward auth)
set -e
D=/srv/gard/stacks/selkies; mkdir -p $D; USERS="admin1 uzytkownik1 uzytkownik2"
{ echo "# wygenerowane przez selkies-gen.sh $(date +%F)"; echo "services:"; } > $D/docker-compose.yml
: > $D/porty.txt; p=3101
for u in $USERS; do
  uid=$(id -u $u); gid=$(id -g $u); n=$(echo $u | tr 'A-Z_.' 'a-z--')
  mkdir -p /srv/selkies/$u/.local/share/QGIS/QGIS3/profiles/default/QGIS
  printf '[qgis]\nparallel_rendering=true\nmax_threads=-1\nmap_update_interval=250\nenable_render_caching=true\n' > /srv/selkies/$u/.local/share/QGIS/QGIS3/profiles/default/QGIS/QGIS3.ini
  # wyglad jak w Guacamole: xfce4 (pasek, Menu, motyw Mint) i katalogi XDG z domu konta; kopia domyslnych ustawien webtopa
  H=/home/$u; S=/srv/selkies/$u
  mkdir -p $S/.config; X=$H/.config/xfce4; [ -d $X ] || X=/home/uzytkownik1/.config/xfce4   # nowe konto: wyglad jak u uzytkownik1
  if [ -d $X ] && [ ! -e $S/.config/xfce4.z-guacamole ]; then
    [ -d $S/.config/xfce4 ] && mv $S/.config/xfce4 $S/.config/xfce4.webtop-domyslny
    cp -a $X $S/.config/xfce4; touch $S/.config/xfce4.z-guacamole
  fi
  [ -f $H/.config/user-dirs.dirs ] && cp -a $H/.config/user-dirs.dirs $H/.config/user-dirs.locale $S/.config/ 2>/dev/null || true
  PD=$(grep XDG_DESKTOP_DIR $S/.config/user-dirs.dirs 2>/dev/null | grep -o 'HOME/[^"]*' | cut -d/ -f2)
  grep -qs 'XDG_DESKTOP_DIR="$HOME/"' $S/.config/user-dirs.dirs && PD=.; PD=${PD:-Desktop}
  mkdir -p $S/$PD; cp /usr/share/applications/org.qgis.qgis.desktop $S/$PD/QGIS.desktop; chmod +x $S/$PD/QGIS.desktop
  chown -R $uid:$gid $S; chmod 700 $S
  cat >> $D/docker-compose.yml <<Y
  $n:
    image: selkies-qgis:2
    container_name: selkies-$n
    restart: unless-stopped
    environment: { PUID: "$uid", PGID: "$gid", TZ: Europe/Warsaw, LANG: pl_PL.UTF-8, LC_ALL: pl_PL.UTF-8, LANGUAGE: "pl_PL:pl", TITLE: "Pulpit Linux - $u", SELKIES_ENABLE_SHARING: "false" }
    ports: [ "127.0.0.1:$p:3000" ]
    shm_size: 1gb
    mem_limit: 4g
    volumes:
      - /srv/selkies/$u:/config
      - /usr/share/themes:/config/.themes:ro
      - /usr/share/icons:/config/.icons:ro
      - /usr/share/fonts/truetype/ubuntu:/config/.fonts/ubuntu:ro
      - /usr/share/gard:/usr/share/gard:ro
      - type: bind
        source: /home/$u
        target: /config/Dom
        bind: { propagation: rslave }
Y
  echo "$u $p" >> $D/porty.txt; p=$((p+1))
done
cd $D && docker compose up -d 2>&1 | tail -3; cat porty.txt
