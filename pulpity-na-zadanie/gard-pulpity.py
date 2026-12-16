#!/usr/bin/env python3
"""GARD: pulpity Selkies na zadanie (10.12.2026).

  gard-pulpity.py start-serwer  - usluga na 127.0.0.1:8097; Caddy kieruje tu zalogowanego uzytkownika,
                                  gdy jego pulpit nie odpowiada (502). Uruchamia TYLKO pulpit tej osoby
                                  (login z naglowka X-Authentik-Username, ustawianego przez Authentika)
                                  i pokazuje strone "Uruchamiam pulpit...", ktora sama sie odswieza.
  gard-pulpity.py wylacz        - (timer co 5 min) zatrzymuje pulpity, z ktorymi nikt nie jest polaczony
                                  od PROG_MINUT minut. Dotyczy tylko kontenerow z listy WLACZONE.
  gard-pulpity.py stan          - tabela: pulpit, port, polaczenia, ile minut bez polaczenia.

Ustawienia: /etc/gard-pulpity/ustawienia.conf, mapa login -> port: /etc/gard-pulpity/konta.txt
Stan (ostatnia aktywnosc): /var/lib/gard-pulpity/<kontener>.aktywny
"""
import html, http.server, json, os, subprocess, sys, syslog, threading, time

KATALOG_USTAWIEN = os.environ.get("GARD_PULPITY_ETC", "/etc/gard-pulpity")
KATALOG_STANU = os.environ.get("GARD_PULPITY_STAN", "/var/lib/gard-pulpity")
ADRES, PORT = "127.0.0.1", int(os.environ.get("GARD_PULPITY_PORT", "8097"))
_blokada = threading.Lock()
_ostatni_start = {}


def log(tekst):
    syslog.syslog(syslog.LOG_INFO, tekst)
    print(tekst, flush=True)


def ustawienia():
    u = {"WLACZONE": "", "PROG_MINUT": "60"}
    try:
        for linia in open(os.path.join(KATALOG_USTAWIEN, "ustawienia.conf"), encoding="utf-8"):
            linia = linia.strip()
            if linia and not linia.startswith("#") and "=" in linia:
                k, v = linia.split("=", 1)
                u[k.strip()] = v.strip().strip('"')
    except FileNotFoundError:
        pass
    return u


def konta():
    """login Authentika -> port hosta (ta sama mapa co w Caddyfile)."""
    m = {}
    for linia in open(os.path.join(KATALOG_USTAWIEN, "konta.txt"), encoding="utf-8"):
        cz = linia.split()
        if len(cz) == 2 and not cz[0].startswith("#"):
            m[cz[0]] = cz[1]
    return m


def docker(*args):
    return subprocess.run(["docker", *args], capture_output=True, text=True, timeout=120)


def pulpity():
    """port hosta -> {nazwa, dziala} dla kontenerow selkies-* (takze zatrzymanych)."""
    nazwy = docker("ps", "-a", "--filter", "name=^selkies-", "--format", "{{.Names}}").stdout.split()
    if not nazwy:
        return {}
    wynik = {}
    for k in json.loads(docker("inspect", *nazwy).stdout or "[]"):
        for wiazania in (k.get("HostConfig", {}).get("PortBindings") or {}).values():
            for w in wiazania or []:
                wynik[w.get("HostPort")] = {"nazwa": k["Name"].lstrip("/"), "dziala": k["State"]["Running"]}
    return wynik


def polaczenia(port):
    r = subprocess.run(["ss", "-Htn", "state", "established", f"( sport = :{port} )"],
                       capture_output=True, text=True)
    return len([l for l in r.stdout.splitlines() if l.strip()])


def zapisz_aktywnosc(nazwa, kiedy=None):
    os.makedirs(KATALOG_STANU, exist_ok=True)
    with open(os.path.join(KATALOG_STANU, nazwa + ".aktywny"), "w") as f:
        f.write(str(int(kiedy or time.time())))


def ostatnia_aktywnosc(nazwa):
    try:
        return int(open(os.path.join(KATALOG_STANU, nazwa + ".aktywny")).read().strip())
    except (FileNotFoundError, ValueError):
        return None


def objety(nazwa, u, klucz="WLACZONE"):
    w = u.get(klucz, "").split()
    return "*" in w or nazwa in w


IDLE_PY = r'''
import ctypes
class I(ctypes.Structure):
    _fields_=[("w",ctypes.c_ulong),("s",ctypes.c_int),("k",ctypes.c_int),("t",ctypes.c_ulong),("idle",ctypes.c_ulong),("m",ctypes.c_ulong)]
x=ctypes.cdll.LoadLibrary("libX11.so.6"); s=ctypes.cdll.LoadLibrary("libXss.so.1")
x.XOpenDisplay.restype=ctypes.c_void_p; x.XDefaultRootWindow.argtypes=[ctypes.c_void_p]; x.XDefaultRootWindow.restype=ctypes.c_ulong
s.XScreenSaverAllocInfo.restype=ctypes.POINTER(I); s.XScreenSaverQueryInfo.argtypes=[ctypes.c_void_p,ctypes.c_ulong,ctypes.POINTER(I)]
d=x.XOpenDisplay(b":1"); i=s.XScreenSaverAllocInfo(); s.XScreenSaverQueryInfo(d,x.XDefaultRootWindow(d),i); print(i.contents.idle//1000)
'''


def bezczynnosc(nazwa):
    """sekundy bez ruchu myszy i klawiatury na pulpicie (X11 MIT-SCREEN-SAVER), None gdy nie da sie odczytac."""
    r = subprocess.run(["docker", "exec", "-i", "-u", "abc", nazwa, "python3", "-"],
                       input=IDLE_PY, capture_output=True, text=True, timeout=30)
    try:
        return int(r.stdout.strip().splitlines()[-1])
    except (ValueError, IndexError):
        return None


def powiadom(nazwa, tekst):
    skrypt = ('p=$(pgrep -u abc -f xfce4-notifyd | head -1); '
              'export $(tr "\\0" "\\n" < /proc/$p/environ | grep ^DBUS_SESSION_BUS_ADDRESS); '
              'notify-send -u critical -i dialog-warning "Pulpit GARD" "$1"')
    subprocess.run(["docker", "exec", "-u", "abc", "-e", "DISPLAY=:1", nazwa, "sh", "-c", skrypt, "_", tekst],
                   capture_output=True, timeout=30)


def znacznik(nazwa, rodzaj):
    return os.path.join(KATALOG_STANU, f"{nazwa}.{rodzaj}")


# ---------------------------------------------------------------- uruchamianie

STRONA = """<!doctype html><html lang="pl"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">{odswiez}
<title>Pulpit Linux</title><style>
body{{margin:0;font-family:system-ui,sans-serif;background:#f4f4f2;color:#222;display:flex;min-height:100vh;align-items:center;justify-content:center}}
@media(prefers-color-scheme:dark){{body{{background:#1e1e1e;color:#eee}}}}
.k{{max-width:30rem;padding:2rem;text-align:center}} h1{{font-size:1.3rem;margin:0 0 .6rem}} p{{line-height:1.5;margin:.4rem 0}}
.s{{width:2rem;height:2rem;margin:0 auto 1.2rem;border:3px solid #9993;border-top-color:#3b82f6;border-radius:50%;animation:o 1s linear infinite}}
@keyframes o{{to{{transform:rotate(360deg)}}}}</style></head><body><div class="k">{kolko}<h1>{tytul}</h1><p>{tekst}</p></div></body></html>"""


def strona(tytul, tekst, odswiez=True):
    return STRONA.format(
        odswiez='<meta http-equiv="refresh" content="4">' if odswiez else "",
        kolko='<div class="s"></div>' if odswiez else "",
        tytul=html.escape(tytul), tekst=tekst).encode()


def uruchom_dla(login, sciezka="/"):
    port = konta().get(login)
    if not port:
        return 403, strona("Brak pulpitu", "To konto nie ma pulpitu Linux. Napisz do biura.", False)
    with _blokada:
        p = pulpity().get(port)
        if not p:
            log(f"start: brak kontenera dla portu {port} (login {login})")
            return 500, strona("Błąd", "Nie znaleziono pulpitu tego konta. Napisz do biura.", False)
        uspiony = znacznik(p["nazwa"], "wylaczony-bezczynnosc")
        if not p["dziala"] and os.path.exists(uspiony):
            if "uruchom=1" not in sciezka:
                # wylaczony z powodu bezczynnosci: nie wlaczamy sam z siebie (karta przeladowuje sie
                # automatycznie) - dopiero po kliknieciu przycisku
                return 200, strona("Pulpit wyłączony",
                                   "Pulpit wyłączył się, bo przez dłuższy czas nikt go nie używał.<br><br>"
                                   '<a href="/?uruchom=1" style="display:inline-block;padding:.7rem 1.4rem;'
                                   'background:#3b82f6;color:#fff;border-radius:8px;text-decoration:none">'
                                   "Uruchom pulpit</a>", False)
            os.remove(uspiony)
        if not p["dziala"] and time.time() - _ostatni_start.get(p["nazwa"], 0) > 30:
            _ostatni_start[p["nazwa"]] = time.time()
            zapisz_aktywnosc(p["nazwa"])
            r = docker("start", p["nazwa"])
            log(f"start: {p['nazwa']} dla {login} -> {'OK' if r.returncode == 0 else r.stderr.strip()}")
            if r.returncode != 0:
                return 500, strona("Błąd", "Nie udało się uruchomić pulpitu. Napisz do biura.", False)
    return 503, strona("Uruchamiam pulpit…",
                       "Twój pulpit Linux się uruchamia. To trwa zwykle 10–20 sekund; "
                       "strona odświeży się sama.")


class Obsluga(http.server.BaseHTTPRequestHandler):
    def _odpowiedz(self):
        login = self.headers.get("X-Authentik-Username", "").strip()
        if self.headers.get("Upgrade", "").lower() == "websocket":
            # automatyczne ponowne laczenie otwartej karty NIE uruchamia pulpitu (np. po wylaczeniu
            # z powodu bezczynnosci) - uruchamia dopiero otwarcie/odswiezenie strony (F5)
            kod, tresc = 503, b"pulpit wylaczony - odswiez strone"
        elif not login:
            kod, tresc = 403, strona("Brak logowania", "Zaloguj się przez logowanie.example.com.", False)
        else:
            kod, tresc = uruchom_dla(login, self.path)
        self.send_response(kod)
        self.send_header("Content-Type", "text/html; charset=utf-8")
        self.send_header("Cache-Control", "no-store")
        self.send_header("Retry-After", "4")
        self.send_header("Content-Length", str(len(tresc)))
        self.end_headers()
        if self.command != "HEAD":
            self.wfile.write(tresc)

    do_GET = do_POST = do_HEAD = _odpowiedz

    def log_message(self, *a):
        pass


def start_serwer():
    log(f"gard-pulpity: nasluchuje na {ADRES}:{PORT}")
    http.server.ThreadingHTTPServer((ADRES, PORT), Obsluga).serve_forever()


# ---------------------------------------------------------------- wylaczanie

def wylacz():
    u, teraz = ustawienia(), time.time()
    prog = int(u["PROG_MINUT"]) * 60
    for port, p in sorted(pulpity().items()):
        if not p["dziala"]:
            continue
        if os.path.exists(znacznik(p["nazwa"], "wylaczony-bezczynnosc")):
            os.remove(znacznik(p["nazwa"], "wylaczony-bezczynnosc"))   # uruchomiony inna droga
        n = polaczenia(port)
        if n > 0 or ostatnia_aktywnosc(p["nazwa"]) is None:
            zapisz_aktywnosc(p["nazwa"])   # polaczony albo pierwszy raz widziany: liczymy od teraz
            if n > 0 and objety(p["nazwa"], u, "BEZCZYNNOSC_OBJETE"):
                sprawdz_bezczynnosc(p["nazwa"], u)
            continue
        bez = teraz - ostatnia_aktywnosc(p["nazwa"])
        if bez >= prog and objety(p["nazwa"], u):
            r = docker("stop", "-t", "30", p["nazwa"])
            log(f"wylacz: {p['nazwa']} (bez polaczenia {int(bez // 60)} min) -> "
                f"{'OK' if r.returncode == 0 else r.stderr.strip()}")


def sprawdz_bezczynnosc(nazwa, u):
    """Polaczony, ale nikt nie rusza myszka ani klawiatura: ostrzezenie, potem zatrzymanie."""
    prog = int(u.get("PROG_BEZCZYNNOSCI_MINUT", "120")) * 60
    przed = min(300, max(60, prog // 5))          # ostrzezenie: 1-5 min przed wylaczeniem
    idle = bezczynnosc(nazwa)
    if idle is None:
        return
    ostrz = znacznik(nazwa, "ostrzezony")
    if idle < prog - przed:
        if os.path.exists(ostrz):
            os.remove(ostrz)       # ktos sie ruszyl - odliczanie od nowa
        return
    if not os.path.exists(ostrz):
        # zawsze najpierw ostrzezenie, a wylaczenie najwczesniej `przed` sekund po nim
        powiadom(nazwa, f"Brak aktywności. Pulpit wyłączy się za ok. {przed // 60} min. "
                        "Rusz myszką, żeby go zatrzymać, i zapisz pracę.")
        with open(ostrz, "w") as f:
            f.write(str(int(time.time())))
        log(f"ostrzezenie: {nazwa} (bez myszy/klawiatury {idle // 60} min)")
        return
    try:
        od_ostrzezenia = time.time() - int(open(ostrz).read().strip() or 0)
    except ValueError:
        od_ostrzezenia = 0
    if idle >= prog and od_ostrzezenia >= przed - 30:
        open(znacznik(nazwa, "wylaczony-bezczynnosc"), "w").close()
        r = docker("stop", "-t", "30", nazwa)
        log(f"wylacz: {nazwa} (polaczony, ale bez myszy/klawiatury {idle // 60} min) -> "
            f"{'OK' if r.returncode == 0 else r.stderr.strip()}")
        os.remove(ostrz)


def stan():
    u, teraz = ustawienia(), time.time()
    print(f"{'pulpit':28} {'port':5} {'dziala':6} {'pol.':4} {'min bez pol.':12} auto-wylaczanie")
    for port, p in sorted(pulpity().items()):
        a = ostatnia_aktywnosc(p["nazwa"])
        print(f"{p['nazwa']:28} {port:5} {'tak' if p['dziala'] else 'nie':6} "
              f"{polaczenia(port) if p['dziala'] else '-':<4} "
              f"{int((teraz - a) // 60) if a else '-':<12} {'tak' if objety(p['nazwa'], u) else 'nie'}")
    print(f"\nprog: {u['PROG_MINUT']} min, objete: {u['WLACZONE'] or '(nikt)'}")
    print(f"bezczynnosc przy otwartej karcie: prog {u.get('PROG_BEZCZYNNOSCI_MINUT', '120')} min, "
          f"objete: {u.get('BEZCZYNNOSC_OBJETE') or '(nikt)'}")
    for port, p in sorted(pulpity().items()):
        if p["dziala"] and objety(p["nazwa"], u, "BEZCZYNNOSC_OBJETE"):
            i = bezczynnosc(p["nazwa"])
            print(f"  {p['nazwa']}: bez myszy/klawiatury {i // 60 if i is not None else '?'} min")


if __name__ == "__main__":
    syslog.openlog("gard-pulpity")
    {"start-serwer": start_serwer, "wylacz": wylacz, "stan": stan}.get(
        sys.argv[1] if len(sys.argv) > 1 else "", lambda: sys.exit(__doc__))()
