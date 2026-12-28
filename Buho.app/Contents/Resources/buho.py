"""Buho: lee tus sensores SmartLife (Tuya Cloud), guarda el historial y sirve el panel."""
import hashlib, ipaddress, json, os, re, signal, secrets, socket, sqlite3, subprocess, sys, threading, time
from datetime import datetime, timedelta
from http.server import ThreadingHTTPServer, BaseHTTPRequestHandler
from pathlib import Path
from urllib.parse import urlparse, parse_qs

BASE = Path(__file__).resolve().parent
DATA = Path.home() / "Library/Application Support/Buho"     # claves e historial
DATA.mkdir(parents=True, exist_ok=True)
CONFIG = DATA / "config.json"
if not CONFIG.exists():
    CONFIG.write_text('{\n  "apiKey": "",\n  "apiSecret": "",\n  "apiRegion": "eu",\n  "segundos": 150\n}\n', encoding="utf-8")
    CONFIG.chmod(0o600)
AGENT = Path.home() / "Library/LaunchAgents/local.buho.plist"
PORT = 8765
VERSION = "v11"
REPO = "https://raw.githubusercontent.com/kaoskinkae/buho/main/"
FILES = ("Info.plist", "MacOS/Buho", "Resources/buho.py", "Resources/index.html",
         "Resources/icono.png", "Resources/Buho.icns")
URL = f"http://127.0.0.1:{PORT}/"
TEMP = ("va_temperature", "temp_current")
HUM = ("va_humidity", "humidity_value")
CONTACT = ("doorcontact_state", "contact_state", "door_contact_state")
WATER = ("watersensor_state", "water_sensor_state", "waterleak_state")
MOTION = ("pir", "shock_state")       # movimiento y vibración

PHONE = DATA / "movil.json"          # existe solo si se permite el acceso desde el móvil
fails = []

LANGS = ("es", "en", "fr", "de", "it", "pt")
LANG_FILE = DATA / "idioma"

def system_lang():
    try:
        out = subprocess.run(["defaults", "read", "-g", "AppleLanguages"], capture_output=True, text=True).stdout
        m = re.search(r'"?([a-z]{2})[-_"]', out)
        return m.group(1) if m else "en"
    except OSError:
        return "en"

DEFAULT_LANG = system_lang()

def lang():
    try:
        code = LANG_FILE.read_text().strip()
    except OSError:
        code = DEFAULT_LANG
    return code if code in LANGS else "en"

def tr(text):
    """Las traducciones están en index.html, una sola vez para el panel y el programa."""
    code = lang()
    if code == "es": return text
    m = re.search(r"/\*I18N\*/(.*?)/\*FIN\*/", (BASE / "index.html").read_text(encoding="utf-8"), re.S)
    row = json.loads(m.group(1)).get(text) if m else None
    return row[LANGS.index(code) - 1] if row else text

def phone_config():
    try:
        return json.loads(PHONE.read_text())
    except (OSError, ValueError):
        return None

def address():
    r = subprocess.run(["scutil", "--get", "LocalHostName"], capture_output=True, text=True) if sys.platform == "darwin" else None
    host = r.stdout.strip() + ".local" if r and r.stdout.strip() else ""
    if not host:
        with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as u:
            u.connect(("10.255.255.255", 1)); host = u.getsockname()[0]
    return f"http://{host}:{PORT}"

def show_phone():
    c = phone_config()
    if c:
        msg = f"{tr('En el iPhone, con el wifi de casa, abre Safari y escribe:')}\n\n{address()}\n\nPIN: {c['pin']}"
        subprocess.Popen(["osascript", "-e", "on run a", "-e",
            'display dialog (item 1 of a) with title "Búho en el iPhone" buttons {"OK"}', "-e", "end run", msg])

def toggle_phone():
    if PHONE.exists():
        PHONE.unlink()
    else:
        PHONE.write_text(json.dumps({"pin": f"{secrets.randbelow(10**6):06d}", "token": secrets.token_urlsafe(32)}))
        PHONE.chmod(0o600)
        show_phone()

LOGIN = """<!DOCTYPE html><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<meta name="apple-mobile-web-app-capable" content="yes"><link rel="apple-touch-icon" href="/icono.png"><title>Búho</title>
<body style="font-family:-apple-system;text-align:center;background:#06163f;color:#fff;padding-top:60px">
<img src="/icono.png" width="96" alt=""><form method="post" action="/entrar"><p>PIN</p>
<input name="pin" inputmode="numeric" maxlength="6" autofocus style="font-size:24px;width:150px;text-align:center;border-radius:8px;border:0;padding:8px">
<p><button style="font-size:18px;padding:8px 24px;border-radius:8px;border:0">ENTRAR</button></p></form>"""

lock = threading.RLock()
wake = threading.Event()
db = sqlite3.connect(DATA / "historial.db", check_same_thread=False)
db.executescript("""
create table if not exists lect(id text, ts integer, campo text, v real, primary key(id,ts,campo));
create table if not exists ev(id text, ts integer, activo integer, primary key(id,ts));
""")
state = {"mode": "real", "rooms": [], "sensors": [], "updated": None, "error": None}
scales, imported, last_log, notified = {}, set(), {}, set()

def now(): return int(time.time() * 1000)

def load_config():
    try:
        c = json.loads(CONFIG.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return None
    return c if c.get("apiKey") and c.get("apiSecret") else None

def is_active(v): return 1 if str(v).lower() in ("true", "1", "alarm", "pir") else 0

def notify(msg):
    if sys.platform == "darwin":
        subprocess.run(["osascript", "-e", "on run argv", "-e",
                        'display notification (item 1 of argv) with title "Buho" sound name "Glass"',
                        "-e", "end run", msg], check=False)

def notify_once(key, on, msg):
    if on and key not in notified:
        notified.add(key); notify(msg)
    elif not on:
        notified.discard(key)

def temp_scale(cloud, dev, code):
    if (dev, code) not in scales:
        r = cloud.getproperties(dev)
        if not r or not r.get("success"):
            return 10
        for s in r["result"].get("status", []):
            try:
                scales[(dev, s["code"])] = 10 ** int(json.loads(s.get("values") or "{}").get("scale", 0))
            except (ValueError, KeyError, TypeError):
                pass
    return scales.get((dev, code), 10)

def hum_value(v): return v / 10 if v > 100 else v

def import_log(cloud, dev, days, tscale):
    r = cloud.getdevicelog(dev, start=-days, evtype="7", max_fetches=10)
    with lock:
        for l in ((r or {}).get("result") or {}).get("logs", []):
            code, ts, v = l.get("code"), int(l.get("event_time", 0)), l.get("value")
            try:
                if code == "shock_state":     # cada aviso es una vibración
                    db.execute("insert or ignore into ev values(?,?,1)", (dev, ts))
                    db.execute("insert or ignore into ev values(?,?,0)", (dev, ts + 1))
                elif code in CONTACT + WATER + MOTION:
                    db.execute("insert or ignore into ev values(?,?,?)", (dev, ts, is_active(v)))
                elif code in TEMP:
                    db.execute("insert or ignore into lect values(?,?,'t',?)", (dev, ts, float(v) / tscale))
                elif code in HUM:
                    db.execute("insert or ignore into lect values(?,?,'h',?)", (dev, ts, hum_value(float(v))))
            except (ValueError, TypeError):
                pass
        db.commit()

def activations(dev, since):
    """Momentos en que pasa de reposo a activo."""
    with lock:
        prev = db.execute("select activo from ev where id=? and ts<? order by ts desc limit 1", (dev, since)).fetchone()
        rows = db.execute("select ts,activo from ev where id=? and ts>=? order by ts", (dev, since)).fetchall()
    prev, out = (prev[0] if prev else 0), []
    for ts, a in rows:
        if a and not prev: out.append(ts)
        prev = a
    return out, rows

def battery(st):
    for k in ("battery_percentage", "va_battery", "battery"):
        if isinstance(st.get(k), (int, float)):
            return int(st[k]), st[k] <= 20     # el porcentaje manda sobre "battery_state"
    s = st.get("battery_state")
    return {"low": 10, "middle": 50, "high": 100}.get(s), s == "low"

def trend(dev, field, value, ts, minimum):
    """Cuánto ha subido (+) o bajado (-) respecto a hace una hora; 0 si apenas cambia."""
    with lock:
        row = db.execute("select v from lect where id=? and campo=? and ts<=? and ts>? order by ts desc limit 1",
                         (dev, field, ts - 3600000, ts - 10800000)).fetchone() or \
              db.execute("select v from lect where id=? and campo=? and ts>? and ts<=? order by ts limit 1",
                         (dev, field, ts - 3600000, ts - 600000)).fetchone()
    diff = round(value - row[0], 1) if row else 0
    return diff if abs(diff) >= minimum else 0

def devices(cloud):
    out, query = [], {"size": "50"}
    while True:
        r = cloud.cloudrequest("/v1.0/iot-01/associated-users/devices", query=query)
        if not r or not r.get("success"):
            raise RuntimeError((r or {}).get("msg") or (r or {}).get("Error") or "sin respuesta de Tuya")
        res = r["result"]
        out += res.get("devices", [])
        if not res.get("has_more"): return out
        query["last_row_key"] = res.get("last_row_key")

def poll(cloud):
    rooms, sensors, ts = [], [], now()
    midnight = int(datetime.now().replace(hour=0, minute=0, second=0, microsecond=0).timestamp() * 1000)
    report = []
    for d in devices(cloud):
        dev, name = d["id"], d.get("name") or d["id"]
        status, cat = d.get("status") or [], d.get("category") or "?"
        if not status:      # la lista a veces llega sin datos: se piden aparte
            status = (cloud.getstatus(dev) or {}).get("result") or []
        st = {s["code"]: s.get("value") for s in status}
        report.append(f"{name} [{cat}] " + (", ".join(f"{k}={v}" for k, v in st.items()) or "sin datos"))
        pct, low = battery(st)
        item = {"id": dev, "name": name, "battery": pct, "low": low, "online": bool(d.get("online", d.get("isOnline", True)))}
        tcode = next((c for c in TEMP if c in st), None)
        acode = next((c for c in CONTACT + WATER + MOTION if c in st), None)
        if not tcode and not acode:
            if cat in ("mcs", "sj"):      # sensor sin dato reconocible: que al menos se vea
                item.update(type="water" if cat == "sj" else "door", active=None, today=0)
                sensors.append(item)
            continue
        tscale = temp_scale(cloud, dev, tcode) if tcode else 10
        if dev not in imported:          # primera vez: trae lo que Tuya conserve (hasta 7 días)
            import_log(cloud, dev, 7, tscale); imported.add(dev); last_log[dev] = time.time()
        if tcode:
            t = st[tcode] / tscale
            h = next((hum_value(st[c]) for c in HUM if c in st), None)
            item.update(temp=t, hum=None if h is None else round(h), dt=trend(dev, "t", t, ts, 0.3),
                        dh=0 if h is None else trend(dev, "h", h, ts, 2))
            if item["online"]:
                with lock:
                    db.execute("insert or ignore into lect values(?,?,'t',?)", (dev, ts, t))
                    if h is not None: db.execute("insert or ignore into lect values(?,?,'h',?)", (dev, ts, h))
                    db.commit()
            rooms.append(item)
        elif acode == "shock_state":
            if time.time() - last_log[dev] >= 900:
                import_log(cloud, dev, 1, 10); last_log[dev] = time.time()
            with lock:
                t_last = db.execute("select max(ts) from ev where id=? and activo=1", (dev,)).fetchone()[0]
            a = bool(t_last and ts - t_last < 900000)
            item.update(type="door" if "puerta" in name.lower() else "drawer", sense="vib", active=a,
                        today=len(activations(dev, midnight)[0]))
            sensors.append(item)
            notify_once("on" + dev, a, f"{tr('Vibración')}: {name}")
        else:
            a = is_active(st[acode])
            n = name.lower()
            kind = "water" if acode in WATER else "window" if "ventana" in n else "drawer" if "caj" in n else "door"
            q = "select activo from ev where id=? order by ts desc limit 1"
            last = db.execute(q, (dev,)).fetchone()
            changed = not last or last[0] != a
            if changed or time.time() - last_log[dev] > (900 if acode in MOTION else 3600):   # capta aperturas rápidas
                import_log(cloud, dev, 1, 10); last_log[dev] = time.time()
                with lock:
                    last = db.execute(q, (dev,)).fetchone()
                    if not last or last[0] != a:
                        db.execute("insert or ignore into ev values(?,?,?)", (dev, ts, a)); db.commit()
            item.update(type=kind, active=bool(a), today=len(activations(dev, midnight)[0]))
            if acode in MOTION: item["sense"] = "mov"
            sensors.append(item)
            notify_once("on" + dev, a == 1, f"💧 {tr('Agua detectada')}: {name}" if kind == "water"
                        else f"{tr('Movimiento' if acode in MOTION else 'Abierto')}: {name}")
        notify_once("bat" + dev, low, f"🪫 {tr('Batería baja')}: {name}")
    state.update(rooms=sorted(rooms, key=lambda x: x["name"]), sensors=sensors, updated=ts, error=None, report=report)

def worker(on_update):
    import tinytuya
    cloud, used = None, None
    while True:
        cfg = load_config()
        if not cfg:
            time.sleep(5); continue
        try:
            keys = (cfg.get("apiRegion", "eu"), cfg["apiKey"].strip(), cfg["apiSecret"].strip())
            if cloud is None or cloud.error or keys != used:
                cloud, used = tinytuya.Cloud(apiRegion=keys[0], apiKey=keys[1], apiSecret=keys[2]), keys
            poll(cloud)
        except Exception as e:
            state["error"] = f"{tr('No se pudo leer SmartLife')}: {e}"
            cloud = None
        on_update()
        wake.wait(max(60, int(cfg.get("segundos", 150)))); wake.clear()

def history(dev, rng):
    n = datetime.now()
    start = {"day": n.replace(hour=0, minute=0, second=0, microsecond=0), "week": n - timedelta(days=7),
             "month": n - timedelta(days=30), "year": datetime(n.year, 1, 1)}.get(rng, n - timedelta(days=1))
    since = int(start.timestamp() * 1000)
    step = {"day": 600, "week": 3600, "month": 21600, "year": 86400}.get(rng, 600) * 1000
    with lock:
        rows = db.execute("select (ts/?)*?, avg(case when campo='t' then v end), avg(case when campo='h' then v end) "
                          "from lect where id=? and ts>=? group by ts/? order by 1", (step, step, dev, since, step)).fetchall()
    acts, events = activations(dev, since)
    fmt = {"day": "%Y%m%d%H", "year": "%Y%m"}.get(rng, "%Y%m%d")
    buckets, t = {}, start
    while t <= n:
        buckets.setdefault(t.strftime(fmt), [int(t.timestamp() * 1000), 0])
        t += timedelta(hours=1) if rng == "day" else timedelta(days=1)
    for a in acts:
        k = datetime.fromtimestamp(a / 1000).strftime(fmt)
        if k in buckets: buckets[k][1] += 1
    return {"points": [[r[0], r[1], None if r[2] is None else round(r[2])] for r in rows],
            "buckets": list(buckets.values()), "events": events[-20:]}

class Handler(BaseHTTPRequestHandler):
    def log_message(self, *a): pass

    def send(self, body, kind, code=200):
        self.send_response(code)
        self.send_header("Content-Type", kind); self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store"); self.end_headers(); self.wfile.write(body)

    def access(self):
        """'ok' en este Mac; en la red de casa, solo si está permitido y con PIN."""
        ip = ipaddress.ip_address(self.client_address[0])
        host = (self.headers.get("Host") or "").rsplit(":", 1)[0].lower()
        if ip.is_loopback:
            return "ok" if host in ("127.0.0.1", "localhost") else "no"
        c = phone_config()
        try:
            ipaddress.ip_address(host)
        except ValueError:
            if not host.endswith(".local"): return "no"
        if not c or not ip.is_private:
            return "no"
        cookies = [x.strip() for x in (self.headers.get("Cookie") or "").split(";")]
        return "ok" if f"buho={c['token']}" in cookies else "pin"

    def local(self):
        return ipaddress.ip_address(self.client_address[0]).is_loopback and self.access() == "ok"

    def save_keys(self):
        # solo desde este Mac; la cabecera propia impide que otra web la envíe
        if not self.local() or self.headers.get("X-Buho") != "1":
            return self.send(b"no", "text/plain", 403)
        try:
            d = json.loads(self.rfile.read(min(int(self.headers.get("Content-Length") or 0), 1000)))
            key, secret = d["apiKey"].strip(), d["apiSecret"].strip()
            assert key.isalnum() and secret.isalnum()
        except Exception:
            return self.send(b"mal", "text/plain", 400)
        CONFIG.write_text(json.dumps({"apiKey": key, "apiSecret": secret, "apiRegion": "eu", "segundos": 150}, indent=2))
        CONFIG.chmod(0o600)
        state["error"] = None
        wake.set()
        self.send(b"ok", "text/plain")

    def post_app(self):
        """Acciones que solo se admiten desde este Mac."""
        if not self.local() or self.headers.get("X-Buho") != "1":
            return self.send(b"no", "text/plain", 403)
        if self.path == "/api/idioma":
            code = self.rfile.read(min(int(self.headers.get("Content-Length") or 0), 2)).decode("ascii", "ignore")
            if code in LANGS: LANG_FILE.write_text(code)
            return self.send(b"ok", "text/plain")
        try:
            action = look if self.path == "/api/revisar" else update_now
            self.send((action() or "").encode(), "text/plain")
        except Exception as e:
            self.send(str(e)[:200].encode(), "text/plain; charset=utf-8", 500)

    def do_POST(self):
        if self.path in ("/api/revisar", "/api/buscar", "/api/idioma"):
            return self.post_app()
        if self.path == "/api/claves":
            return self.save_keys()
        c = phone_config()
        if self.path != "/entrar" or self.access() == "no" or not c:
            return self.send(b"no", "text/plain", 403)
        fails[:] = [t for t in fails if time.time() - t < 900]
        if len(fails) >= 5:
            return self.send(tr("Demasiados intentos. Espera 15 minutos.").encode(), "text/plain; charset=utf-8", 429)
        body = self.rfile.read(min(int(self.headers.get("Content-Length") or 0), 100)).decode("ascii", "ignore")
        ok = secrets.compare_digest(parse_qs(body).get("pin", [""])[0].encode(), c["pin"].encode())
        if not ok: fails.append(time.time())
        self.send_response(303); self.send_header("Location", "/")
        if ok:
            self.send_header("Set-Cookie", f"buho={c['token']}; Max-Age=31536000; HttpOnly; SameSite=Strict; Path=/")
        self.send_header("Content-Length", "0"); self.end_headers()

    def do_GET(self):
        who = self.access()
        if who == "no":
            return self.send(b"no", "text/plain", 403)
        u = urlparse(self.path); q = parse_qs(u.query)
        if u.path == "/api/version":
            return self.send(VERSION.encode(), "text/plain")
        if u.path == "/icono.png":
            return self.send((BASE / "icono.png").read_bytes(), "image/png")
        if who == "pin":
            return self.send(LOGIN.replace("ENTRAR", tr("Entrar")).encode(), "text/html; charset=utf-8", 200 if u.path == "/" else 401)
        if u.path == "/api/claves" and self.local():
            return self.send(b"ok", "text/plain")
        if u.path == "/":
            return self.send((BASE / "index.html").read_bytes(), "text/html; charset=utf-8")
        if u.path == "/api/data" and load_config():
            return self.send(json.dumps(state).encode(), "application/json")
        if u.path == "/api/history" and load_config():
            r = history(q.get("id", [""])[0], q.get("range", ["day"])[0])
            return self.send(json.dumps(r).encode(), "application/json")
        self.send(b"no", "text/plain", 404)   # sin claves: el panel muestra datos de ejemplo

def icon_image(alert=False, update=False):
    """Búho blanco para la barra de menús, con los ojos y el pico calados."""
    from PIL import Image, ImageDraw
    img = Image.new("RGBA", (512, 512), (0, 0, 0, 0)); d = ImageDraw.Draw(img)
    white, hole = (255, 255, 255, 255), (0, 0, 0, 0)
    d.polygon([(60, 20), (200, 100), (70, 230)], fill=white)        # orejas
    d.polygon([(452, 20), (312, 100), (442, 230)], fill=white)
    d.ellipse((56, 70, 456, 500), fill=white)
    for x in (172, 340):
        d.ellipse((x - 74, 160, x + 74, 308), fill=hole)
        d.ellipse((x - 30, 204, x + 30, 264), fill=white)
    d.polygon([(214, 300), (298, 300), (256, 382)], fill=hole)
    if update:                                   # punto amarillo: hay versión nueva
        d.ellipse((340, 4, 508, 172), fill=(255, 196, 0, 255))
    if alert:
        d.ellipse((322, 322, 508, 508), fill=(230, 40, 40, 255))
    return img.resize((128, 128), Image.LANCZOS)

def has_alert():
    return bool(state["error"]) or any(x["low"] for x in state["rooms"] + state["sensors"]) or \
        any(s["type"] == "water" and s["active"] for s in state["sensors"])

def app_icon():
    try:
        from AppKit import NSApplication, NSImage
        NSApplication.sharedApplication().setApplicationIconImage_(
            NSImage.alloc().initWithContentsOfFile_(str(BASE / "Buho.icns")))
    except ImportError:
        pass

def window():
    """Ventana propia del panel (proceso aparte del icono de la barra)."""
    import webview
    app_icon()
    w = webview.create_window("Buho", URL, width=620, height=480)
    def fit(height):
        """El panel pide la altura que ocupan sus sensores."""
        w.resize(680, max(360, min(int(height) + 30, 860)))
    w.expose(fit)
    webview.start()

win = None

def open_panel():
    global win
    if win is None or win.poll() is not None:
        win = subprocess.Popen([sys.executable, str(BASE / "buho.py"), "--ventana"])

def toggle_autostart():
    import plistlib
    if AGENT.exists():
        AGENT.unlink()
    else:
        AGENT.parent.mkdir(parents=True, exist_ok=True)
        AGENT.write_bytes(plistlib.dumps({"Label": "local.buho", "RunAtLoad": True,
            "ProgramArguments": [str(BASE.parent / "MacOS/Buho"), "--fondo"]}))

def fetch(path):
    import requests
    r = requests.get(REPO + path, timeout=30)
    r.raise_for_status()
    return r.content

def number(version):
    return int(version.strip().lstrip("v"))

def latest():
    """La versión publicada, si es más nueva que esta."""
    remote = fetch("version.txt").decode().strip()
    return remote if number(remote) > number(VERSION) else None

def check_update():
    """Instala la versión publicada si es más nueva. Devuelve cuál, o None."""
    remote = latest()
    if not remote:
        return None
    sums = dict(line.split()[::-1] for line in fetch("SHA256SUMS").decode().splitlines() if line.strip())
    files = {}
    for name in FILES:
        path = "Buho.app/Contents/" + name
        files[name] = fetch(path)
        if hashlib.sha256(files[name]).hexdigest() != sums.get(path):
            raise ValueError(f"descarga incompleta: {name}")
    compile(files["Resources/buho.py"], "buho.py", "exec")   # que no esté roto
    if f'VERSION = "{remote}"'.encode() not in files["Resources/buho.py"]:
        raise ValueError("la versión publicada no cuadra")
    contents = BASE.parent
    for name, body in files.items():                         # primero todo aparte...
        (contents / (name + ".nuevo")).write_bytes(body)
    for name in FILES:                                       # ...y luego se cambia
        os.replace(contents / (name + ".nuevo"), contents / name)
    (contents / "MacOS/Buho").chmod(0o755)
    return remote

updating = threading.Lock()

def update_now():
    with updating:
        version = check_update()
        if version:
            threading.Timer(2, restart).start()
        return version

def look():
    """Solo mira y avisa: instalar lo decide la persona."""
    version = latest()
    state["update"] = version
    if version:
        notify_once("upd" + version, True, f"{tr('Nueva versión disponible')}: {version}")
    return version

def update_loop(on_change):
    time.sleep(10)
    while True:
        try:
            look(); on_change()
        except Exception as e:
            print("Actualización:", e, flush=True)
        time.sleep(3600)

def restart():
    """Cierra todos los procesos del búho y vuelve a abrir la app."""
    window_open = subprocess.run(["pgrep", "-f", "Contents/Resources/buho.py --ventana"], capture_output=True).returncode == 0
    cmd = 'sleep 3; open "$1"' if window_open else 'sleep 3; open "$1" --args --fondo'
    subprocess.Popen(["/bin/sh", "-c", cmd, "sh", str(BASE.parent.parent)], start_new_session=True)
    r = subprocess.run(["pgrep", "-f", "Contents/Resources/buho.py"], capture_output=True, text=True)
    for pid in r.stdout.split():
        if int(pid) != os.getpid():
            try: os.kill(int(pid), signal.SIGTERM)
            except OSError: pass
    os._exit(0)

def close_old():
    """Si sigue abierta una versión anterior, la cierra para que no tape a esta."""
    from urllib.request import urlopen
    try:
        if urlopen(URL + "api/version", timeout=3).read().decode() == VERSION: return False
    except OSError:
        pass
    r = subprocess.run(["pgrep", "-f", "Contents/Resources/(buho|pulpi).py"], capture_output=True, text=True)
    for pid in r.stdout.split():
        if int(pid) != os.getpid():
            try: os.kill(int(pid), signal.SIGTERM)
            except OSError: pass
    time.sleep(2)
    return True

def main():
    if "--ventana" in sys.argv:
        return window()
    try:
        server = ThreadingHTTPServer(("0.0.0.0", PORT), Handler)
    except OSError:
        if not close_old():
            return window()     # ya estaba en marcha: solo abre la ventana
        server = ThreadingHTTPServer(("0.0.0.0", PORT), Handler)
    threading.Thread(target=server.serve_forever, daemon=True).start()
    import pystray
    M, I = pystray.MenuItem, pystray.Menu
    def quit_(icon):
        if win and win.poll() is None: win.terminate()
        icon.stop()
    icon = pystray.Icon("buho", icon_image(), "Buho", menu=I(
        M(lambda i: tr("Abrir panel"), lambda: open_panel(), default=True),
        M(lambda i: tr("Ajustes (claves de SmartLife)"), lambda: subprocess.run(["open", "-e", str(CONFIG)])),
        M(lambda i: tr("Ver desde el iPhone (wifi de casa)"), lambda: toggle_phone(), checked=lambda i: PHONE.exists()),
        M(lambda i: tr("Mostrar dirección y PIN"), lambda: show_phone(), visible=lambda i: PHONE.exists()),
        M(lambda i: tr("Abrir al iniciar sesión"), lambda: toggle_autostart(), checked=lambda i: AGENT.exists()),
        M(lambda i: f"{tr('Instalar')} {state.get('update')}", lambda: update_now(), visible=lambda i: bool(state.get("update"))),
        M(lambda i: tr("Salir"), quit_)))
    def ready(i):
        i.visible = True
    def refresh():                 # AppKit solo admite cambios desde el hilo principal
        def change():
            icon.icon = icon_image(has_alert(), bool(state.get("update")))
            icon.update_menu()
        try:
            from PyObjCTools import AppHelper
            AppHelper.callAfter(change)
        except ImportError:
            change()
    threading.Thread(target=worker, args=(refresh,), daemon=True).start()
    if BASE.parent.name == "Contents":
        threading.Thread(target=update_loop, args=(refresh,), daemon=True).start()
    try:
        from AppKit import NSApplication
        NSApplication.sharedApplication().setActivationPolicy_(1)   # sin icono en el Dock
    except ImportError:
        pass
    if "--fondo" not in sys.argv: open_panel()
    icon.run(setup=ready)

if __name__ == "__main__":
    main()
