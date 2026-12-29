"""Dev loop MyDuit: jalankan app + hot reload otomatis.

Pakai:
  python dev.py            -> jalankan app, tunggu, lalu auto hot reload
                              setiap kali kamu simpan file .dart
  python dev.py --once     -> jalankan app saja, lalu biarkan (pakai 'r' manual)

Tekan Ctrl+C untuk berhenti.
"""
import subprocess, threading, time, os, sys, re, glob

FLUTTER = r"D:\dev\flutter338\flutter\bin\flutter.bat"
PROJ = os.path.dirname(os.path.abspath(__file__))
LIB = os.path.join(PROJ, "lib")

env = dict(os.environ)
env.update({
    "PUB_CACHE": r"D:\dev\cache\pub",
    "GRADLE_USER_HOME": r"D:\dev\cache\gradle",
    "ANDROID_HOME": r"C:\Users\User\AppData\Local\Android\Sdk",
    "ANDROID_SDK_ROOT": r"C:\Users\User\AppData\Local\Android\Sdk",
    "JAVA_HOME": r"D:\dev\jdk17",
    "PATH": r"D:\dev\flutter338\flutter\bin;D:\dev\jdk17\bin;"
            r"C:\Users\User\AppData\Local\Android\Sdk\platform-tools;" + os.environ["PATH"],
})

READY_MARKS = ("Flutter run key commands", "Dart VM Service")
log = []
ready = threading.Event()
editing = threading.Event()   # set saat kita sendiri menyentuh file

run_args = [FLUTTER, "run", "-d", "emulator-5554", "--debug", "--no-pub"]
if os.path.exists(os.path.join(PROJ, "ai_key.json")):
    run_args.append("--dart-define-from-file=ai_key.json")

proc = subprocess.Popen(
    run_args,
    cwd=PROJ, env=env,
    stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
    text=True, bufsize=1, errors="replace",
)

ANSI = re.compile(r"\x1b\[[0-9;?]*[a-zA-Z]")

def reader():
    for line in proc.stdout:
        clean = ANSI.sub("", line).rstrip()
        log.append(clean)
        # teruskan output flutter ke layar
        if clean.strip():
            print("   " + clean, flush=True)
        if any(m in clean for m in READY_MARKS):
            ready.set()

threading.Thread(target=reader, daemon=True).start()

def snapshot():
    """mtime semua file .dart + pubspec (untuk deteksi save)."""
    files = glob.glob(os.path.join(LIB, "**", "*.dart"), recursive=True)
    files.append(os.path.join(PROJ, "pubspec.yaml"))
    out = {}
    for f in files:
        try:
            st = os.stat(f)
            out[f] = (st.st_mtime, st.st_size)
        except OSError:
            pass
    return out

print("\n[*] Menjalankan MyDuit... (build + install, sekali saja)\n", flush=True)
t0 = time.time()
if not ready.wait(timeout=600):
    print("\n[X] Gagal siap. 15 baris terakhir:")
    print("\n".join(log[-15:]))
    proc.kill(); sys.exit(1)

print(f"\n[OK] App jalan dalam {time.time()-t0:.1f}s")
print("=" * 62)
print("  SIMPAN file .dart mana pun -> otomatis hot reload (<1 detik)")
print("  'r' = hot reload manual     'R' = hot restart")
print("  'q' = keluar                Ctrl+C = berhenti")
print("=" * 62 + "\n", flush=True)

if "--once" in sys.argv:
    # mode manual: teruskan stdin ke flutter
    for line in sys.stdin:
        proc.stdin.write(line); proc.stdin.flush()
        if line.strip() == "q":
            break
    sys.exit(0)

prev = snapshot()
try:
    while proc.poll() is None:
        time.sleep(0.35)
        cur = snapshot()
        if editing.is_set():
            editing.clear(); prev = cur; continue
        changed = [f for f in cur if prev.get(f) != cur[f]]
        if changed:
            prev = cur
            name = os.path.basename(changed[0])
            extra = f" (+{len(changed)-1} file)" if len(changed) > 1 else ""
            print(f"\n>>> Perubahan: {name}{extra} -> hot reload", flush=True)
            n = len(log)
            t = time.time()
            proc.stdin.write("r\n"); proc.stdin.flush()
            while time.time() - t < 30:
                time.sleep(0.05)
                if any("Reloaded" in l for l in log[n:]):
                    print(f"<<< Selesai dalam {time.time()-t:.2f}s\n", flush=True)
                    break
except KeyboardInterrupt:
    print("\n[*] Berhenti.", flush=True)
finally:
    try:
        proc.stdin.write("q\n"); proc.stdin.flush(); time.sleep(1)
    except Exception:
        pass
    try:
        proc.kill()
    except Exception:
        pass
