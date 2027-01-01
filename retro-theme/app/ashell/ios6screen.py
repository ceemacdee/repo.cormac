"""The iOS 6 lock screen and control centre, inside a-Shell or a-Shell mini (free, App Store).

a-Shell runs Python in its own process, so ctypes can reach UIKit. This shows ../index.html in a web view of its own,
full screen over a-Shell, and does for it what ../App.swift does. No signing, no Apple Account and nothing to renew.
UIKit is only touched on the main thread (`main`). What the page or the phone says goes through `inbox`."""
import ctypes, json, os, queue, sys, threading, time, urllib.parse

ID, BOOL, LONG, DOUBLE, FLOAT, ULONG = (ctypes.c_void_p, ctypes.c_bool, ctypes.c_long, ctypes.c_double, ctypes.c_float,
                                        ctypes.c_ulong)
HOME = os.path.join(os.path.expanduser("~"), "Documents")
FOLDER = os.path.join(HOME, ".ios6")
LOG = os.path.join(HOME, "ios6-log.txt")
ENDED = os.path.join(FOLDER, "ended")
# What iOS can call back into is never let go: it may still be called after this program has ended.
kept = vars(ctypes).setdefault("_ios6_kept", [])
current = None
REFUSED = (-1, -2, -3, -4, -8, -9)        # LAError: failed, cancelled in some way, or too many tries


def log(text):
    try:
        with open(LOG, "a") as f:
            f.write(time.strftime("%H:%M:%S ") + text + "\n")
    except OSError:
        pass


class Rect(ctypes.Structure):
    _fields_ = [(n, DOUBLE) for n in ("x", "y", "width", "height")]


class Descriptor(ctypes.Structure):
    _fields_ = [("reserved", ULONG), ("size", ULONG), ("signature", ctypes.c_char_p)]


class Block(ctypes.Structure):
    _fields_ = [("isa", ID), ("flags", ctypes.c_int), ("reserved", ctypes.c_int), ("invoke", ID), ("descriptor", ID)]


class ObjC:
    def __init__(self):
        self.lib = ctypes.CDLL("/usr/lib/libobjc.A.dylib")
        for name in ("UIKit", "WebKit", "AVFoundation", "AVKit", "MediaPlayer", "LocalAuthentication"):
            ctypes.CDLL("/System/Library/Frameworks/%s.framework/%s" % (name, name))
        for name, result, takes in (
                ("objc_getClass", ID, [ctypes.c_char_p]), ("sel_registerName", ID, [ctypes.c_char_p]),
                ("object_getClass", ID, [ID]), ("class_getInstanceMethod", ID, [ID, ID]),
                ("method_getImplementation", ID, [ID]), ("method_setImplementation", ID, [ID, ID]),
                ("class_replaceMethod", ID, [ID, ID, ID, ctypes.c_char_p]),
                ("objc_allocateClassPair", ID, [ID, ctypes.c_char_p, ctypes.c_size_t]),
                ("objc_registerClassPair", None, [ID]),
                ("objc_autoreleasePoolPush", ID, []), ("objc_autoreleasePoolPop", None, [ID])):
            f = getattr(self.lib, name)
            f.restype, f.argtypes = result, takes
        self.send = ctypes.cast(self.lib.objc_msgSend, ID).value
        libc = ctypes.CDLL(None)
        self.work = ctypes.CFUNCTYPE(None, ID)
        self.dispatch = libc.dispatch_async_f
        self.dispatch.restype, self.dispatch.argtypes = None, [ID, ID, self.work]
        self.main_queue = ctypes.addressof(ctypes.c_char.in_dll(libc, "_dispatch_main_q"))
        self.block_class = ctypes.addressof(ctypes.c_char.in_dll(libc, "_NSConcreteGlobalBlock"))
        self.turns, self.count = {}, 0
        self.turn = self.work(self._turn)
        kept.append(self.turn)

    def cls(self, name):
        found = self.lib.objc_getClass(name.encode())
        if not found:
            raise OSError("no class " + name)
        return found

    def sel(self, name):
        return self.lib.sel_registerName(name.encode())

    def call(self, result, obj, selector, *args):
        """[obj selector...], with `args` as (type, value) pairs."""
        f = ctypes.CFUNCTYPE(result, ID, ID, *(t for t, _ in args))(self.send)
        return f(obj, self.sel(selector), *(v for _, v in args))

    def new(self, name):
        return self.call(ID, self.call(ID, self.cls(name), "alloc"), "init")

    def responds(self, obj, selector):
        return bool(obj) and self.call(BOOL, obj, "respondsToSelector:", (ID, self.sel(selector)))

    def string(self, text):
        return self.call(ID, self.cls("NSString"), "stringWithUTF8String:", (ctypes.c_char_p, text.encode()))

    def text(self, string):
        raw = self.call(ctypes.c_char_p, string, "UTF8String") if string else None
        return raw.decode("utf-8", "replace") if raw else ""

    def items(self, group):
        if self.responds(group, "allObjects"):
            group = self.call(ID, group, "allObjects")
        n = self.call(ULONG, group, "count") if group else 0
        return [self.call(ID, group, "objectAtIndex:", (ULONG, i)) for i in range(n)]

    def json(self, obj):
        """A dictionary from the page, as Python's own."""
        if not obj or not self.call(BOOL, self.cls("NSJSONSerialization"), "isValidJSONObject:", (ID, obj)):
            return {}
        data = self.call(ID, self.cls("NSJSONSerialization"), "dataWithJSONObject:options:error:", (ID, obj), (ULONG, 0),
                         (ID, None))
        return json.loads(ctypes.string_at(self.call(ID, data, "bytes"), self.call(ULONG, data, "length")))

    def block(self, signature, result, *takes):
        """A function as the block some of iOS's calls want."""
        def made(function):
            f = ctypes.CFUNCTYPE(result, ID, *takes)(function)
            about = Descriptor(0, ctypes.sizeof(Block), signature)
            b = Block(self.block_class, 1 << 28 | 1 << 30, 0, ctypes.cast(f, ID).value, ctypes.addressof(about))
            kept.append((f, about, b))
            return ctypes.addressof(b)
        return made

    def main(self, job, wait=15.0):
        """What `job()` answers on the main thread, or raises there."""
        self.count += 1
        number, turn = self.count, [job, threading.Event(), None, None]
        self.turns[number] = turn
        self.dispatch(self.main_queue, number, self.turn)
        if not turn[1].wait(wait):
            self.turns.pop(number, None)
            raise TimeoutError("the iPhone was busy")
        if turn[3] is not None:
            raise turn[3]
        return turn[2]

    def _turn(self, number):
        turn = self.turns.pop(number, None)
        if turn is None:
            return
        pool = self.lib.objc_autoreleasePoolPush()
        try:
            turn[2] = turn[0]()
        except BaseException as e:
            turn[3] = e
        finally:
            self.lib.objc_autoreleasePoolPop(pool)
            turn[1].set()


class Busy(OSError):
    """a-Shell's window can't take the screen yet."""


class Phone:
    def __init__(self, want="lock"):
        self.o = ObjC()
        self.inbox = queue.Queue()
        self.want = want
        self.web = self.screen = self.slider = self.route = self.maker = None
        self.hooked = self.asked = None
        self.ready = self.torch = self.back = self.again = False
        self.place, self.left, self.opened_at, self.told, self.heard = "lock", None, 0.0, None, time.monotonic()
        mini = os.environ.get("APPNAME") == "a-Shell-mini"
        self.address = ("ashellmini" if mini else "ashell") + ":ios6%20control"

    # ---------------------------------------------------------------- running

    def run(self):
        for again in range(40):
            try:
                self.o.main(self._present, 20)          # a-Shell itself may still be starting
                break
            except Busy as e:
                if again == 39:
                    raise OSError(str(e))
                time.sleep(.15)
        log("shown")
        try:
            while not self.back:
                self._step()
        finally:
            self.o.main(self._close)
            log("closed")

    def _step(self):
        try:
            jobs = [self.inbox.get(timeout=.4)]
        except queue.Empty:
            jobs = []
        while not self.inbox.empty():
            jobs.append(self.inbox.get())
        last = {m.get("cmd"): i for i, m in enumerate(jobs)}
        for i, m in enumerate(jobs):
            if m.get("cmd") in ("brightness", "volume") and last[m["cmd"]] != i:
                continue                                    # a finger still sliding: only where it is now
            try:
                self.handle(m)
            except Exception as e:
                log("%s: %r" % (m.get("cmd"), e))
        if self.asked and time.monotonic() - self.asked > 40:       # no answer at all: the slider goes back
            self.inbox.put({"cmd": "asked", "ok": False, "code": -4})
        try:
            self._update()
        except Exception as e:
            log("update: %r" % e)

    def handle(self, m):
        cmd = m.get("cmd")
        self.heard = time.monotonic()
        if cmd == "ready":
            self.ready, self.told = True, None
            self.tell("window.ios6back=%s" % json.dumps(self.address))
            self._update()
            self.show(self.want)
        elif cmd == "opened":
            self.show(m["url"])
        elif cmd == "place":
            self.place = m.get("value", "lock")
        elif cmd == "unlock":
            self.asked, self.again = time.monotonic(), True
            self.o.main(self._ask)
        elif cmd == "asked":
            log("unlock: %s %s %s" % (m["ok"], m["code"], m.get("why", "")))
            self.asked = None
            could_not = not m["ok"] and m["code"] not in REFUSED
            if could_not and self.again:                    # iOS couldn't show Face ID: once more
                self.asked, self.again = time.monotonic(), False
                time.sleep(.5)
                self.o.main(self._ask)
                return
            # This lock guards nothing, so it only stays shut when a person was turned down or cancelled, not when iOS
            # couldn't ask at all.
            self.tell("window.ios6.%s()" % ("unlocked" if m["ok"] or could_not else "denied"))
        elif cmd == "home":
            self.o.main(lambda: self.o.call(None, self._app(), "suspend"))
        elif cmd == "open":
            self.open(m["url"])
        elif cmd == "music":
            # iOS lets only apps that said so beforehand control Music, and a-Shell didn't. Shortcuts can.
            name = {"previous": "Previous Song", "next": "Next Song"}.get(m.get("do"), "Play Pause")
            self.open("shortcuts://x-callback-url/run-shortcut?name=%s&x-success=%s&x-cancel=%s&x-error=%s" % (
                (urllib.parse.quote(name),) + (urllib.parse.quote(self.address, safe=""),) * 3))
        elif cmd == "brightness":
            self.o.main(lambda: self.o.call(None, self._display(), "setBrightness:", (DOUBLE, float(m["value"]))))
        elif cmd == "volume":
            self.o.main(lambda: self._volume(float(m["value"])))
        elif cmd == "torch":
            self.o.main(self._light)
        elif cmd == "airplay":
            self.o.main(lambda: self._press(self.route))
        elif cmd == "quit":
            self.back = True

    def show(self, where):
        """`where`: lock, control, or control?undo=Wi-Fi when that shortcut didn't run."""
        place, _, more = where.partition("?")
        self.want = place = "control" if place == "control" else "lock"
        undo = urllib.parse.parse_qs(more).get("undo", [""])[0]
        self.place = place
        if self.ready:
            self.tell("window.ios6.show(%s,%s)" % (json.dumps(place), json.dumps(undo)))

    def open(self, url):
        self.opened_at = time.time()
        def go():
            o = self.o
            address = o.call(ID, o.cls("NSURL"), "URLWithString:", (ID, o.string(url)))
            if address:
                o.call(None, self._app(), "openURL:options:completionHandler:", (ID, address),
                       (ID, o.call(ID, o.cls("NSDictionary"), "dictionary")), (ID, None))
        self.o.main(go)

    def tell(self, script):
        o = self.o
        o.main(lambda: o.call(None, self.web, "evaluateJavaScript:completionHandler:", (ID, o.string(script + ";null")),
                              (ID, None)))

    def _update(self):
        now = self.o.main(self._look)
        away = now.pop("away")
        if away and self.left is None:
            self.left = time.time()
            if self.left - self.opened_at > 5:              # not one of our own shortcuts: locked again
                self.show("lock")
        elif not away and self.left is not None:
            if time.time() - self.left > 60 and self.place != "lock" and self.want != "control":
                self.show("lock")
            self.left, self.heard = None, time.monotonic()
        if away or not self.ready:
            return
        if now != self.told:
            self.told = now
            self.tell("window.ios6.state(%s)" % json.dumps(now))
        quiet = time.monotonic() - self.heard
        if quiet > 15:                                      # iOS ended the page to save memory
            log("the page was loaded again")
            self.ready, self.heard, self.want = False, time.monotonic(), "lock"
            self.o.main(self._load)
        elif quiet > 5:
            self.tell("window.webkit.messageHandlers.ios.postMessage({cmd:'here'})")

    # ---------------------------------------------------------------- on the main thread

    def _app(self):
        return self.o.call(ID, self.o.cls("UIApplication"), "sharedApplication")

    def _window(self):
        """a-Shell's window in front, and what answers for it."""
        o = self.o
        scenes = o.items(o.call(ID, self._app(), "connectedScenes"))
        scenes.sort(key=lambda s: o.call(LONG, s, "activationState") % 3)
        for scene in scenes:
            delegate = o.call(ID, scene, "delegate")
            window = o.call(ID, delegate, "window") if o.responds(delegate, "window") else None
            if window and o.call(ID, window, "rootViewController"):
                return scene, delegate, window
        raise Busy("a-Shell has no window yet")

    def _display(self):
        return self.o.call(ID, self.o.call(ID, self.screen, "view"), "window") and \
            self.o.call(ID, self.scene, "screen")

    def _class(self, name, parent):
        o = self.o
        made = o.lib.objc_getClass(name.encode())
        if not made:
            made = o.lib.objc_allocateClassPair(o.cls(parent), name.encode(), 0)
            o.lib.objc_registerClassPair(made)
        return made

    def _present(self):
        o, call = self.o, self.o.call
        self.scene, delegate, window = self._window()
        root = call(ID, window, "rootViewController")
        if call(ID, root, "presentedViewController"):
            raise Busy("a-Shell is showing something else")

        # A screen with no status bar and no home line: both of its answers are UIKit's own "yes".
        kind = self._class("iOS6Screen", "UIViewController")
        yes = o.lib.method_getImplementation(
            o.lib.class_getInstanceMethod(o.cls("UIResponder"), o.sel("canResignFirstResponder")))
        for name in ("prefersStatusBarHidden", "prefersHomeIndicatorAutoHidden"):
            o.lib.class_replaceMethod(kind, o.sel(name), yes, b"B@:")
        self.screen = call(ID, call(ID, kind, "alloc"), "init")

        # What the page says arrives here.
        kind = self._class("iOS6Ear", "NSObject")
        @ctypes.CFUNCTYPE(None, ID, ID, ID, ID)
        def heard(_self, _selector, _maker, message):
            self.inbox.put(o.json(call(ID, message, "body")))
        kept.append(heard)
        o.lib.class_replaceMethod(kind, o.sel("userContentController:didReceiveScriptMessage:"), ctypes.cast(heard, ID),
                                  b"v@:@@")
        setup = o.new("WKWebViewConfiguration")
        self.maker = call(ID, setup, "userContentController")
        call(None, self.maker, "addScriptMessageHandler:name:", (ID, call(ID, call(ID, kind, "alloc"), "init")),
             (ID, o.string("ios")))

        view = call(ID, self.screen, "view")
        size = call(Rect, view, "bounds")
        black = call(ID, o.cls("UIColor"), "blackColor")
        call(None, view, "setBackgroundColor:", (ID, black))
        # Volume only changes through Apple's slider, and AirPlay through Apple's button: both sit behind the page.
        box = Rect(40, 300, 200, 40)
        self.slider = call(ID, call(ID, o.cls("MPVolumeView"), "alloc"), "initWithFrame:", (Rect, box))
        self.route = call(ID, call(ID, o.cls("AVRoutePickerView"), "alloc"), "initWithFrame:", (Rect, box))
        self.web = call(ID, call(ID, o.cls("WKWebView"), "alloc"), "initWithFrame:configuration:", (Rect, size),
                        (ID, setup))
        call(None, self.web, "setAutoresizingMask:", (ULONG, 2 | 16))
        call(None, self.web, "setOpaque:", (BOOL, False))
        call(None, self.web, "setBackgroundColor:", (ID, black))
        scroll = call(ID, self.web, "scrollView")
        call(None, scroll, "setScrollEnabled:", (BOOL, False))
        call(None, scroll, "setContentInsetAdjustmentBehavior:", (LONG, 2))
        for part in (self.slider, self.route, self.web):
            call(None, view, "addSubview:", (ID, part))
        self._load()

        device = call(ID, o.cls("UIDevice"), "currentDevice")
        call(None, device, "setBatteryMonitoringEnabled:", (BOOL, True))
        sound = call(ID, o.cls("AVAudioSession"), "sharedInstance")
        call(BOOL, sound, "setCategory:withOptions:error:", (ID, o.string("AVAudioSessionCategoryAmbient")), (ULONG, 1),
             (ID, None))
        call(BOOL, sound, "setActive:error:", (BOOL, True), (ID, None))

        call(BOOL, window, "endEditing:", (BOOL, True))     # a-Shell's keyboard
        call(None, self.screen, "setModalPresentationStyle:", (LONG, 0))
        call(None, root, "presentViewController:animated:completion:", (ID, self.screen), (BOOL, False), (ID, None))
        self._hook(delegate)

    def _load(self):
        o = self.o
        page, folder = (o.call(ID, o.cls("NSURL"), "fileURLWithPath:", (ID, o.string(p)))
                        for p in (os.path.join(FOLDER, "web", "index.html"), os.path.join(FOLDER, "web")))
        o.call(ID, self.web, "loadFileURL:allowingReadAccessToURL:", (ID, page), (ID, folder))

    def _hook(self, delegate):
        """The Home Screen icons open ashell:ios6. While this runs a-Shell would keep that for later, so it comes here;
        every other address still goes to a-Shell."""
        o = self.o
        method = o.lib.class_getInstanceMethod(o.lib.object_getClass(delegate), o.sel("scene:openURLContexts:"))
        if not method:
            return
        kind = ctypes.CFUNCTYPE(None, ID, ID, ID, ID)
        before = o.lib.method_getImplementation(method)
        @kind
        def opened(me, selector, scene, contexts):
            for context in o.items(contexts):
                url = o.text(o.call(ID, o.call(ID, context, "URL"), "absoluteString"))
                word = urllib.parse.unquote(url.partition(":")[2]).lstrip("/").split(" ")
                if url.startswith("ashell") and word[0] == "ios6":
                    self.inbox.put({"cmd": "opened", "url": word[1] if len(word) > 1 else "lock"})
                    return
            kind(before)(me, selector, scene, contexts)
        kept.append(opened)
        o.lib.method_setImplementation(method, ctypes.cast(opened, ID))
        self.hooked = method, before

    def _close(self):
        o = self.o
        if self.hooked:
            o.lib.method_setImplementation(*self.hooked)
        if self.maker:
            o.call(None, self.maker, "removeScriptMessageHandlerForName:", (ID, o.string("ios")))
        if self.screen:
            o.call(None, self.screen, "dismissViewControllerAnimated:completion:", (BOOL, False), (ID, None))

    def _look(self):
        o, call = self.o, self.o.call
        device = call(ID, o.cls("UIDevice"), "currentDevice")
        power = call(LONG, device, "batteryState")
        sound = call(ID, o.cls("AVAudioSession"), "sharedInstance")
        return {"level": round(call(FLOAT, device, "batteryLevel"), 3), "charging": power == 2, "full": power == 3,
                "brightness": round(call(DOUBLE, call(ID, self.scene, "screen"), "brightness"), 3),
                "volume": round(call(FLOAT, sound, "outputVolume"), 3), "torch": self.torch,
                "away": call(LONG, self._app(), "applicationState") == 2}

    def _ask(self):
        """Face ID, or the passcode where iOS won't give a-Shell Face ID."""
        o = self.o
        context = o.new("LAContext")
        @o.block(b"v20@?0B8@12", None, BOOL, ID)
        def answer(_block, ok, error):
            self.inbox.put({"cmd": "asked", "ok": ok, "code": o.call(LONG, error, "code") if error else 0,
                            "why": o.text(o.call(ID, error, "localizedDescription")) if error else ""})
        o.call(None, context, "evaluatePolicy:localizedReason:reply:", (LONG, 2), (ID, o.string("Unlock")), (ID, answer))

    def _volume(self, value):
        o = self.o
        for part in o.items(o.call(ID, self.slider, "subviews")):
            if o.call(BOOL, part, "isKindOfClass:", (ID, o.cls("UISlider"))):
                o.call(None, part, "setValue:animated:", (FLOAT, value), (BOOL, False))
                o.call(None, part, "sendActionsForControlEvents:", (ULONG, 1 << 6))
                return True
        return False

    def _light(self):
        o = self.o
        light = o.call(ID, o.cls("AVCaptureDevice"), "defaultDeviceWithMediaType:", (ID, o.string("vide")))
        if light and o.call(BOOL, light, "hasTorch") and o.call(BOOL, light, "lockForConfiguration:", (ID, None)):
            self.torch = o.call(LONG, light, "torchMode") != 1
            o.call(None, light, "setTorchMode:", (LONG, 1 if self.torch else 0))
            o.call(None, light, "unlockForConfiguration")

    def _press(self, view):
        o = self.o
        for part in o.items(o.call(ID, view, "subviews")):
            if o.call(BOOL, part, "isKindOfClass:", (ID, o.cls("UIButton"))):
                o.call(None, part, "sendActionsForControlEvents:", (ULONG, 1 << 6))
            else:
                self._press(part)


def ended(write=False):
    """Seconds since the last one closed."""
    try:
        if write:
            with open(ENDED, "w") as f:
                f.write(str(time.time()))
        with open(ENDED) as f:
            return time.time() - float(f.read())
    except (OSError, ValueError):
        return 1e9


def main(args=()):
    global current
    if os.environ.get("TERM_PROGRAM") != "a-Shell":
        print("This runs in a-Shell or a-Shell mini on an iPhone.")
        return
    if 0 <= ended() < 2:                # opened again while it was still on screen: a-Shell kept that until now
        ended(True)
        return
    try:
        if os.path.exists(LOG) and os.path.getsize(LOG) > 50000:
            os.remove(LOG)
        log("start %s, %s, Python %s" % (os.uname().machine, os.uname().release, sys.version.split()[0]))
        current = Phone(args[0] if args else "lock")
        current.run()
    except Exception as e:
        log("stopped: %r" % e)
        print("The iOS 6 screen stopped: %s\nDetails are in ios6-log.txt, in a-Shell's folder in Files." % e)
    finally:
        current = None
        ended(True)
