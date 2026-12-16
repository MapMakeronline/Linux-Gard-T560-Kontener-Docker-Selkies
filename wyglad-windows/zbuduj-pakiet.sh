#!/bin/bash
# Pobiera motywy z oryginalnych zrodel i sklada katalog pakiet/ uzywany przez wdroz-kontener.sh.
# Zrodla (licencje w katalogach motywow): Fluent-gtk-theme, Fluent-icon-theme, Win11-icon-theme (GPL-3.0),
# We10XOS-cursors (GPL-3.0), Selawik (OFL, Microsoft). Instalatorow z paczek NIE uruchamiamy - tylko kopiujemy pliki.
set -euo pipefail
D=$(dirname "$(readlink -f "$0")"); P=$D/pakiet; T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
pobierz() { mkdir -p "$T/$1"; curl -fsSL "https://github.com/$2/archive/refs/heads/$3.tar.gz" | tar xz -C "$T/$1" --strip-components=1; }
pobierz gtk vinceliuice/Fluent-gtk-theme master
pobierz fic vinceliuice/Fluent-icon-theme master
pobierz w11 yeyushengfan258/Win11-icon-theme main
pobierz cur yeyushengfan258/We10XOS-cursors master
rm -rf "$P"; mkdir -p "$P/share/themes" "$P/share/icons" "$P/share/fonts/selawik" "$P/share/backgrounds" "$P/gard"
# motyw okien i GTK: Fluent-Light, kwadratowe przyciski jak w Windows
G=$T/gtk/src; M=$P/share/themes/Fluent-Light; mkdir -p $M/gtk-2.0 $M/gtk-3.0 $M/gtk-4.0 $M/xfwm4
cp $T/gtk/COPYING $M/
printf '[Desktop Entry]\nType=X-GNOME-Metatheme\nName=Fluent-Light\nEncoding=UTF-8\n\n[X-GNOME-Metatheme]\nGtkTheme=Fluent-Light\nMetacityTheme=Fluent-Light\nIconTheme=Win11-gard\n' > $M/index.theme
cp $G/gtk-2.0/common/{apps.rc,hacks.rc,main.rc} $M/gtk-2.0/; cp -r $G/gtk-2.0/assets-folder/assets $M/gtk-2.0/assets; cp $G/gtk-2.0/gtkrc $M/gtk-2.0/gtkrc
for v in 3.0 4.0; do cp -r $G/gtk/assets $M/gtk-$v/assets; cp -r $G/gtk/scalable $M/gtk-$v/assets/; cp $G/gtk/$v/gtk-Light.css $M/gtk-$v/gtk.css; cp $G/gtk/$v/gtk-Dark.css $M/gtk-$v/gtk-dark.css; done
cp $G/gtk/thumbnail.png $M/gtk-3.0/
cp $G/xfwm4/assets-square-Light/*.png $M/xfwm4/; cp $G/xfwm4/themerc-square-Light $M/xfwm4/themerc
# ikony Fluent-light (zapasowe dla Win11-gard), ikony panelu ciemne na jasny pasek
I=$T/fic; F=$P/share/icons/Fluent-light; mkdir -p $F
for d in 16 22 24 32 256 scalable symbolic; do mkdir -p $F/$d; cp -rT $I/src/$d $F/$d; [ -d $I/links/$d ] && cp -rT $I/links/$d $F/$d; done
for s in 16 22 24; do [ -d $F/$s/panel ] && find $F/$s/panel -name '*.svg' -type f -exec sed -i 's/#dedede/#363636/g' {} +; done
sed "s/%NAME%/Fluent light/g" $I/src/index.theme > $F/index.theme
# ikony Win11-gard (styl Windows 11, ciemne ikony stanu)
W=$T/w11; N=$P/share/icons/Win11-gard; mkdir -p $N/status
cp $W/COPYING $W/AUTHORS $N/
sed -e 's/^Name=Win11/Name=Win11 GARD/' -e 's/^Inherits=.*/Inherits=Fluent-light,elementary-xfce,hicolor/' -e 's/MacOSX style/Windows 11 style/' $W/src/index.theme > $N/index.theme
cp -r $W/src/{actions,animations,apps,categories,devices,emotes,emblems,mimes,places,preferences} $N/
cp -r $W/src/status/{16,22,24,32,symbolic} $N/status/
sed -i 's/#f2f2f2/#363636/g' $N/status/{16,22,24,32}/*.svg 2>/dev/null || true
cp -r $W/links/{actions,apps,categories,devices,emotes,emblems,mimes,places,status,preferences} $N/
ln -sfn 32 $N/preferences/22
# kursor
cp -r $T/cur/dist $P/share/icons/We10XOS-cursors; cp $T/cur/LICENSE $P/share/icons/We10XOS-cursors/
# czcionka Selawik
curl -fsSL -o $T/selawik.zip https://github.com/microsoft/Selawik/releases/download/1.01/Selawik_Release.zip
python3 -I -c "import zipfile,sys;z=zipfile.ZipFile(sys.argv[1]);[z.extract(n,sys.argv[2]) for n in z.namelist() if n.endswith('.ttf')]" $T/selawik.zip $P/share/fonts/selawik
# wlasne pliki GARD
cp $D/zasoby/gard-start.svg $P/share/icons/; cp $D/zasoby/tapeta-gard-win.jpg $P/share/backgrounds/
cp $D/gard/gtk.css $D/gard/pasek-windows.tar.bz2 $P/gard/
du -sh $P
