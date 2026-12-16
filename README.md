# Linux-Gard-T560-Kontener-Docker-Selkies
Docker Linux Widok Linux i jego ustawienia Selkies

Pulpity Linux (XFCE + QGIS) dla pracowników, uruchamiane w kontenerach [linuxserver/webtop](https://docs.linuxserver.io/images/docker-webtop)
z [Selkies](https://github.com/selkies-project/selkies) i otwierane w przeglądarce (Caddy + Authentik przed nimi).
Każde konto Linuksa ma własny kontener i własny port (127.0.0.1:3101…).

Dane w repozytorium są zanonimizowane: loginy zamienione na `admin1`, `uzytkownik1`, `uzytkownik2`, domena na `example.com`.

## Zawartość
| Katalog | Co jest w środku |
|---|---|
| `stos/` | `selkies-gen.sh` (generuje `docker-compose.yml` i `porty.txt` dla listy kont), przykładowy `docker-compose.yml`, `docker-compose.override.yml` (większa pamięć dla pulpitów z ciężkim QGIS), `ikony-wszyscy.sh` (skróty na pulpicie: Pliki, Poczta, Czas pracy, Zespół) |
| `stos/obraz/` | `selkies-qgis:3` = `selkies-qgis:2` + QGIS 3.44 LTR z qgis.org |
| `stos/obraz-windows/` | warstwa „wygląd Windows” na obrazach `:2`, `:3`, `:2-zosia` (pasek docklike, xfce4-panel-profiles, nazwa konta w menu Start); `zbuduj.sh` buduje pod tymi samymi nazwami, stare zostają jako `<tag>-przed-windows` |
| `stos/obraz-zosia/` | wariant obrazu z małymi dodatkowymi pakietami dla jednego pulpitu |
| `pulpity-na-zadanie/` | usługa `gard-pulpity`: włącza pulpit przy wejściu na stronę, wyłącza po `PROG_MINUT` bez połączenia i po bezczynności (ostrzeżenie na pulpicie); dziennik QGIS |
| `pulpit-xfce/` | wygląd pulpitu sprzed zmian: ustawienia XFCE (`xfconf`) i przyciski paska – pasek na dole, menu Whisker, motyw Mint-Y-Aqua, czcionka Ubuntu |

## Stan
Obrazy: `selkies-qgis:2` (większość pulpitów) i `selkies-qgis:3` (QGIS 3.44). Bez GPU – obraz kodowany na CPU (x264).

## Zmiany
- [`wyglad-windows/`](wyglad-windows/) – wygląd Windows 11 dla pulpitów XFCE (pasek, menu Start, motyw, ikony, skrypty wdrożenia). Zastępuje wygląd z `pulpit-xfce/`; kopia starych ustawień zostaje w każdym pulpicie.
