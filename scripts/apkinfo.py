#!/usr/bin/env python3
"""Prints the package name and the test runner of an APK, without any Android SDK tool.

Usage: python3 scripts/apkinfo.py <file.apk>
Output (one per line, key=value):
  package=com.example.app
  instrumentation=androidx.test.runner.AndroidJUnitRunner   (only in test APKs)
  targetPackage=com.example.app                             (only in test APKs)
  cucumber=yes|no            yes if the APK contains the cucumber-android runner

It reads the binary AndroidManifest.xml inside the APK (a ZIP file).
"""
import struct
import sys
import zipfile

ANDROID_NAME = 0x01010003           # resource id of android:name
ANDROID_TARGET_PACKAGE = 0x01010021  # resource id of android:targetPackage


def read_string_pool(data, off):
    count, _styles, flags, strings_start, _ = struct.unpack_from("<IIIII", data, off + 8)
    utf8 = bool(flags & 0x100)
    offsets = struct.unpack_from("<%dI" % count, data, off + 28)
    base = off + strings_start
    out = []
    for o in offsets:
        p = base + o
        if utf8:
            n = data[p]; p += 2 if n & 0x80 else 1          # length in UTF-16 units (skipped)
            n = data[p]
            if n & 0x80:
                n = ((n & 0x7F) << 8) | data[p + 1]; p += 2
            else:
                p += 1
            out.append(data[p:p + n].decode("utf-8", "replace"))
        else:
            n = struct.unpack_from("<H", data, p)[0]; p += 2
            if n & 0x8000:
                n = ((n & 0x7FFF) << 16) | struct.unpack_from("<H", data, p)[0]; p += 2
            out.append(data[p:p + 2 * n].decode("utf-16-le", "replace"))
    return out


def parse(apk):
    data = zipfile.ZipFile(apk).read("AndroidManifest.xml")
    strings, res_ids, info = [], [], {}
    pos = 8
    while pos < len(data):
        ctype, hsize, size = struct.unpack_from("<HHI", data, pos)
        if ctype == 0x0001:
            strings = read_string_pool(data, pos)
        elif ctype == 0x0180:
            res_ids = list(struct.unpack_from("<%dI" % ((size - 8) // 4), data, pos + 8))
        elif ctype == 0x0102:
            name_idx = struct.unpack_from("<I", data, pos + 20)[0]
            a_start, a_size, a_count = struct.unpack_from("<HHH", data, pos + 24)
            tag = strings[name_idx]
            attrs = {}
            for i in range(a_count):
                a = pos + 16 + a_start + i * a_size
                _ns, n_idx, raw, _sz, _r, dtype, dval = struct.unpack_from("<IIIHBBI", data, a)
                rid = res_ids[n_idx] if n_idx < len(res_ids) else None
                key = rid if rid else strings[n_idx]
                if raw != 0xFFFFFFFF:
                    attrs[key] = strings[raw]
                elif dtype == 0x03:
                    attrs[key] = strings[dval]
            if tag == "manifest" and "package" in attrs:
                info["package"] = attrs["package"]
            elif tag == "instrumentation" and "instrumentation" not in info:
                name = attrs.get(ANDROID_NAME) or attrs.get("name", "")
                if name.startswith("."):
                    name = info.get("package", "") + name
                info["instrumentation"] = name
                info["targetPackage"] = attrs.get(ANDROID_TARGET_PACKAGE) or attrs.get("targetPackage", "")
        pos += size if size else hsize
    z = zipfile.ZipFile(apk)
    info["cucumber"] = "yes" if any(
        b"Lio/cucumber/android/runner/CucumberAndroidJUnitRunner;" in z.read(n)
        for n in z.namelist() if n.startswith("classes") and n.endswith(".dex")) else "no"
    return info


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit("Usage: apkinfo.py <file.apk>")
    try:
        info = parse(sys.argv[1])
    except (OSError, KeyError, zipfile.BadZipFile, struct.error, IndexError) as e:
        sys.exit(f"Cannot read {sys.argv[1]} as an APK: {e}")
    for k in ("package", "instrumentation", "targetPackage", "cucumber"):
        if info.get(k):
            print(f"{k}={info[k]}")
