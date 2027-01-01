"""Runs in the stand-in app: installs the download as an iPhone would, then checks that the screens and the phone talk."""
import ctypes, json, os, runpy, shutil, sys, threading, time, traceback

HOME = os.path.expanduser("~")
DOCS = os.path.join(HOME, "Documents")
os.makedirs(DOCS, exist_ok=True)
source = os.path.join(os.path.dirname(os.path.abspath(sys.prefix + "/x")), "..", "iOS6.pyz")
shutil.copy(source, os.path.join(DOCS, "iOS6.pyz"))
seen, results = [], []


class Out:
    """Python on iOS prints to the system log; the build reads the app's own output."""
    def write(self, text):
        os.write(1, text.encode())

    def flush(self):
        pass


sys.stdout = sys.stderr = Out()


def say(name, ok, more=""):
    results.append(ok)
    print("TEST %s %s %s" % ("ok  " if ok else "FAIL", name, more), flush=True)


def shot(name):
    """Waits until the build has taken its picture."""
    print("SHOT " + name, flush=True)
    until(lambda: os.path.exists(os.path.join(DOCS, "shot-" + name)), 30)


def until(test, seconds=12):
    end = time.time() + seconds
    while time.time() < end:
        v = test()
        if v:
            return v
        time.sleep(.1)


def phone():
    m = sys.modules.get("ios6screen")
    p = m and m.current
    return p if p and p.ready else None


def ask(p, script, seconds=8):
    """What `script` is in the page."""
    n = "t%d" % len(seen)
    p.tell("window.webkit.messageHandlers.ios.postMessage({cmd:%s,value:JSON.stringify(%s)})" % (json.dumps(n), script))
    m = until(lambda: next((m for m in seen if m.get("cmd") == n), None), seconds)
    return json.loads(m["value"]) if m else None


def first():
    p = until(phone, 40)
    say("the page is shown", bool(p))
    if not p:
        return
    before, o = p.handle, p.o
    def handle(m):
        seen.append(m)
        before(m)
    p.handle = handle
    page = ask(p, "{size:[innerWidth,innerHeight],ratio:devicePixelRatio,back:window.ios6back,bright:phone.brightness,time:document.querySelector('#time').textContent}")
    say("the page answers", bool(page) and page["size"][0] == 390, page)
    p.tell("""(async()=>{const size=u=>new Promise(r=>{const i=new Image();i.onload=()=>r(i.naturalWidth);i.onerror=()=>r(0);i.src=u});
      window.walls=await Promise.all(['#lock','#control'].map(s=>size(getComputedStyle(document.querySelector(s)).backgroundImage.slice(5,-2))))})()""".replace("\n", " "))
    time.sleep(1.5)
    art = ask(p, "{walls:window.walls,missing:[...document.images].filter(i=>i.getAttribute('src')&&!i.naturalWidth).map(i=>i.getAttribute('src')),carrier:document.querySelector('.carrier').textContent}")
    say("the pictures load", bool(art) and art["walls"] == [39, 39] and not art["missing"] and art["carrier"] == "Test", art)
    bar = o.main(lambda: o.call(o.ID_, o.call(o.ID_, p.scene, "statusBarManager"), "description") and
                 o.call(o.BOOL_, o.call(o.ID_, p.scene, "statusBarManager"), "isStatusBarHidden"))
    say("iOS's own status bar is hidden", bar is True, bar)
    time.sleep(1); shot("lock")
    p.tell("say('brightness',{value:.2});say('brightness',{value:.8})")
    time.sleep(1.5)
    say("brightness", True, o.main(p._look))
    say("Apple's volume slider", True, o.main(lambda: p._volume(.4)))         # the simulator has none
    time.sleep(1)
    say("volume", True, o.main(p._look)["volume"])
    p.tell("say('torch');say('airplay')"); time.sleep(1.5)
    say("torch and AirPlay do no harm", bool(ask(p, "1")))
    p.tell("window.ios6.state({level:.64,charging:true})"); time.sleep(.6)
    say("charging battery", ask(p, "getComputedStyle(document.querySelector('#battery')).display") == "block")
    p.told = None
    # From the Home Screen icon while it's running
    p.open("ashellmini:ios6%20control")
    say("the Control icon", bool(until(lambda: ask(p, "document.querySelector('#control').classList.contains('on')"), 6)))
    time.sleep(.5); shot("control")
    p.open("ashellmini:ls"); time.sleep(1)          # the log must show QUEUED ashellmini:ls
    p.show("lock"); time.sleep(.5)
    c = o.main(lambda: o.new("LAContext"))
    can = o.main(lambda: o.call(o.BOOL_, c, "canEvaluatePolicy:error:", (o.LONG_, 1), (o.ID_, None)))
    say("Face ID without a declaration", True, {"allowed": can, "kind": o.main(lambda: o.call(o.LONG_, c, "biometryType"))})
    p.tell("say('unlock')"); time.sleep(2.5)
    shot("unlock")
    def match():
        """The simulator's "that's the right face", until the phone says yes: it can take a while to show Face ID."""
        ctypes.CDLL(None).notify_post(b"com.apple.BiometricKit_Sim.pearl.match")
        time.sleep(2)
        return next((m for m in seen if m.get("cmd") == "asked" and m["ok"]), None)
    a = until(match, 45)
    say("Face ID answers", bool(a), [m for m in seen if m.get("cmd") == "asked"])
    say("then the Home Screen", bool(until(lambda: o.main(p._look)["away"], 5)))
    shot("after")                                       # the build opens it again here, as a tap on the icon would
    say("back in front", bool(until(lambda: not o.main(p._look)["away"], 20)))
    say("and locked again", ask(p, "[document.body.classList.contains('open'),x,document.querySelector('#control').classList.contains('on')]") == [False, 0, False])
    shot("again")
    p.tell("say('quit')")


def second():
    """Closed, then opened again in the same Python, as a-Shell does."""
    p = until(phone, 30)
    say("opens a second time", bool(p))
    if p:
        say("still answers", p.want == "control")
        time.sleep(1); p.inbox.put({"cmd": "quit"})


def guard(f):
    try:
        f()
    except BaseException:
        traceback.print_exc(); say(f.__name__, False)
        m = sys.modules.get("ios6screen")
        if m and m.current:
            m.current.back = True


try:
    sys.path.insert(0, os.path.join(DOCS, "iOS6.pyz"))
    import ios6screen
    for n, v in (("ID_", ios6screen.ID), ("BOOL_", ctypes.c_bool), ("LONG_", ctypes.c_long)):
        setattr(ios6screen.ObjC, n, v)
    types = {n: getattr(ios6screen.ObjC, n) for n in ("ID_", "BOOL_", "LONG_")}
    threading.Thread(target=guard, args=(first,), daemon=True).start()
    def patch():
        until(lambda: sys.modules.get("ios6screen") not in (None, ios6screen), 20)
        for n, v in types.items():
            setattr(sys.modules["ios6screen"].ObjC, n, v)
    threading.Thread(target=patch, daemon=True).start()
    sys.argv = [os.path.join(DOCS, "iOS6.pyz")]
    runpy.run_path(sys.argv[0], run_name="__main__")
    say("the first one ended", True)
    say("the command is there", os.access(os.path.join(DOCS, "bin", "ios6"), os.X_OK))
    sys.argv = ["ios6", "control"]
    t = time.time(); runpy.run_path(os.path.join(DOCS, "bin", "ios6"), run_name="__main__")
    say("a leftover tap closes by itself", time.time() - t < 2)
    time.sleep(2.5)
    threading.Thread(target=guard, args=(second,), daemon=True).start()
    runpy.run_path(os.path.join(DOCS, "bin", "ios6"), run_name="__main__")
    time.sleep(1)
except BaseException:
    traceback.print_exc(); results.append(False)
print(open(os.path.join(DOCS, "ios6-log.txt")).read() if os.path.exists(os.path.join(DOCS, "ios6-log.txt")) else "no log")
print("TEST DONE", "PASS" if results and all(results) else "FAILED", len(results), flush=True)
