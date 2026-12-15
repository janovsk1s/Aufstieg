"""Build a self-contained APK. No Gradle dependency resolution or network access."""
from pathlib import Path
import ctypes
import os
import secrets
import subprocess
import tempfile
import zipfile

from prepare import ROOT, WEB, main as prepare_lessons

ANDROID = ROOT / "android"
EXT = ".exe" if os.name == "nt" else ""
SDK = Path(os.environ.get("FLUX_SDK") or os.environ["ANDROID_HOME"]).resolve()
TOOLS = SDK / "build-tools/36.0.0"
JAVA = Path(os.environ["JAVA_HOME"]) / "bin"
BOOT = SDK / "platforms/android-36/android.jar"
OUT = Path(os.environ.get("FLUX_BUILD", ROOT / "build")).resolve()
DEST = OUT / "FLUX-Mobile-2.7.0.apk"
PASS = "FLUX_SIGN_PW"


def run(*args, capture=False, **kwargs):
    return subprocess.run([str(x) for x in args], check=True, stdout=subprocess.PIPE if capture else None,
                          **kwargs).stdout


def protect(value, encode):
    """Encrypt or decrypt the locally generated key password for this Windows account."""
    from ctypes import wintypes as wt

    class Blob(ctypes.Structure):
        _fields_ = [("length", wt.DWORD), ("data", ctypes.POINTER(ctypes.c_ubyte))]
    source = Blob(len(value), (ctypes.c_ubyte * len(value)).from_buffer_copy(value))
    target = Blob()
    crypt = ctypes.windll.crypt32.CryptProtectData if encode else ctypes.windll.crypt32.CryptUnprotectData
    if not crypt(ctypes.byref(source), None, None, None, None, 1, ctypes.byref(target)):
        raise ctypes.WinError()
    try:
        return ctypes.string_at(target.data, target.length)
    finally:
        ctypes.windll.kernel32.LocalFree(target.data)


def signing_identity():
    env = os.environ.copy()
    if "FLUX_KEYSTORE" in env:
        store = Path(env["FLUX_KEYSTORE"])
        if not store.is_file() or not env.get(PASS):
            raise RuntimeError("Provide both FLUX_KEYSTORE and FLUX_SIGN_PW")
        return store, env
    if os.name != "nt":
        raise RuntimeError("Set FLUX_KEYSTORE and FLUX_SIGN_PW for the flux signing alias")
    private = Path(env["LOCALAPPDATA"]) / "FLUX/AndroidSigning"
    private.mkdir(parents=True, exist_ok=True)
    store = private / "flux-mobile.p12"
    encrypted = private / "flux-mobile.dpapi"
    if store.is_file() and not encrypted.is_file():
        raise RuntimeError("Recover the existing signing identity before rebuilding.")
    if not encrypted.exists():
        with encrypted.open("xb") as f:
            f.write(protect(secrets.token_urlsafe(34).encode("ascii"), True))
    env[PASS] = protect(encrypted.read_bytes(), False).decode("ascii")
    if not store.exists():
        run(JAVA / ("keytool"+EXT), "-genkeypair", "-keystore", store, "-storetype", "PKCS12",
            "-alias", "flux", "-keyalg", "RSA", "-keysize", 3072, "-sigalg", "SHA256withRSA",
            "-validity", 10957, "-storepass:env", PASS, "-keypass:env", PASS,
            "-dname", "CN=FLUX Mobile Local", "-noprompt", env=env)
    return store, env


def build():
    prepare_lessons()
    OUT.mkdir(exist_ok=True, parents=True)
    java = JAVA / ("java"+EXT)
    aapt = TOOLS / ("aapt2"+EXT)
    signer = TOOLS / "lib/apksigner.jar"
    with tempfile.TemporaryDirectory(dir=OUT) as tmp:
        tmp = Path(tmp)
        classes = tmp / "classes"
        classes.mkdir()
        run(aapt, "compile", "--dir", ANDROID / "res", "-o", tmp / "res.zip")
        apk = tmp / "plain.apk"
        run(aapt, "link", "-o", apk, "-I", BOOT, "--manifest", ANDROID / "AndroidManifest.xml",
            "-A", WEB, "--min-sdk-version", 26, "--target-sdk-version", 36, tmp / "res.zip")
        run(JAVA / ("javac"+EXT), "-encoding", "UTF-8", "--release", 8, "-classpath",
            BOOT, "-g:none", "-d", classes, *sorted((ANDROID / "src").rglob("*.java")))
        with zipfile.ZipFile(tmp / "compiled.jar", "w") as jar:
            for path in sorted(classes.rglob("*.class")):
                jar.write(path, path.relative_to(classes).as_posix())
        run(java, "-Xmx384m", "-cp", TOOLS / "lib/d8.jar", "com.android.tools.r8.D8",
            "--release", "--lib", BOOT, "--min-api", 26, "--output", tmp, tmp / "compiled.jar")
        with zipfile.ZipFile(apk, "a") as z:
            z.write(tmp / "classes.dex", "classes.dex", compress_type=zipfile.ZIP_DEFLATED)
        run(TOOLS / ("zipalign"+EXT), "-p", "-f", 4, apk, tmp / "aligned.apk")
        key, env = signing_identity()
        run(java, "-jar", signer, "sign", "--ks", key, "--ks-key-alias", "flux", "--ks-pass",
            "env:"+PASS, "--v4-signing-enabled", "false", "--out", tmp / "signed.apk",
            tmp / "aligned.apk", env=env)
        del env[PASS]
        final = tmp / "signed.apk"
        run(java, "-jar", signer, "verify", "--verbose", "--print-certs", final)
        run(TOOLS / ("zipalign"+EXT), "-c", 4, final)
        manifest = run(TOOLS / ("aapt"+EXT), "dump", "permissions", final, capture=True)
        if b"uses-permission" in manifest:
            raise RuntimeError("Phone app must remain permission-free")
        print(manifest.decode().strip())
        with zipfile.ZipFile(final) as z:
            assert z.testzip() is None
            expected = {"assets/"+f.name for f in WEB.iterdir() if f.is_file()}
            assert {k for k in z.namelist() if k.startswith("assets/")} == expected
            for name in expected:
                assert z.read(name) == (WEB / name.split("/")[-1]).read_bytes()
        final.replace(DEST)
    print(DEST.name, DEST.stat().st_size, "bytes")


if __name__ == "__main__":
    build()
