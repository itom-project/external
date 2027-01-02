#!/usr/bin/env python3
# - itom software -
# URL: http://www.uni-stuttgart.de/ito
# Copyright (C) 2026, Institut fuer Technische Optik (ITO),
# Universitaet Stuttgart, Germany
#
# itom is free software; you can redistribute it and/or modify it
# under the terms of the GNU Library General Public Licence as published by
# the Free Software Foundation; either version 2 of the Licence, or (at
# your option) any later version.
#
# itom is distributed in the hope that it will be useful, but
# WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU Library
# General Public Licence for more details.
#
# You should have received a copy of the GNU Library General Public License
# along with itom. If not, see <http://www.gnu.org/licenses/>.
"""Make the installed pip packages of a universal Python universal (macOS).

pip installs the wheels of the architecture of the running interpreter only (or
universal2 wheels, if a package provides them). For every installed distribution with
Mach-O files (extension modules, bundled libraries) that do not contain ARCH yet, this
script downloads the wheel of the same version for ARCH (pip download --platform),
extracts it into a staging folder and merges it into site-packages with
external_lipo_merge.cmake (lipo for binaries, files only existing in the wheel of ARCH
are copied, differing headers are combined with #if).

If there is only a pure Python wheel for ARCH (e.g. for packages compiled with mypyc),
it replaces the installed wheel.

pip installs the wheels that fit the running macOS, which may be newer than the
deployment target. Distributions whose binaries require a newer macOS than --min-macos,
or without a wheel of the installed version for ARCH (e.g. opencv-python 5.1.0.95 only
provides wheels for macOS 15), are replaced by the newest older version with wheels for
both architectures and --min-macos. If there is none, the distribution is reported and
stays as it is; with --strict, this is an error.

Run it with the interpreter whose packages are merged, e.g.:

    python3 -I external_python_universal.py --arch x86_64 --min-macos 14.4 \\
        --stage <dir> --cmake <cmake> --merge-script <external_lipo_merge.cmake>
"""

import argparse
import importlib.metadata
import os
import platform
import shutil
import subprocess
import sys
import sysconfig
import zipfile

MACHO_MAGICS = {
    b"\xcf\xfa\xed\xfe",
    b"\xce\xfa\xed\xfe",
    b"\xfe\xed\xfa\xcf",
    b"\xfe\xed\xfa\xce",
    b"\xca\xfe\xba\xbe",
    b"\xca\xfe\xba\xbf",
}


def is_macho(path):
    try:
        with open(path, "rb") as f:
            return f.read(4) in MACHO_MAGICS
    except OSError:
        return False


def archs(path):
    result = subprocess.run(["lipo", "-archs", path], capture_output=True, text=True)
    return result.stdout.split() if result.returncode == 0 else []


def minos(path, arch):
    """Minimum macOS version of the slice arch of a Mach-O file, as tuple, or None."""
    result = subprocess.run(
        ["otool", "-arch", arch, "-l", path], capture_output=True, text=True)
    lines = result.stdout.splitlines()
    for i, line in enumerate(lines):
        cmd = line.strip()
        if cmd in ("cmd LC_BUILD_VERSION", "cmd LC_VERSION_MIN_MACOSX"):
            key = "minos" if cmd.endswith("BUILD_VERSION") else "version"
            for follow in lines[i + 1:i + 6]:
                parts = follow.split()
                if len(parts) == 2 and parts[0] == key:
                    return tuple(int(x) for x in parts[1].split("."))
    return None


def version_tuple(text):
    return tuple(int(x) for x in text.split("."))


def platform_tags(arch, min_macos):
    """pip download --platform tags: every macOS version up to min_macos for arch."""
    major, minor = (int(x) for x in (min_macos.split(".") + ["0"])[:2])
    tags = []
    for m in range(major, 10, -1):
        tags.append(f"macosx_{m}_0_{arch}")
    tags += [f"macosx_10_{m}_{arch}" for m in range(16, 8, -1)]
    if minor:
        tags.insert(0, f"macosx_{major}_{minor}_{arch}")
    universal = []
    for t in tags:
        universal.append(t.replace(arch, "universal2"))
    return tags + universal


def scan_distributions(site_packages, arch, min_macos):
    """Installed distributions (below site_packages) with Mach-O files.

    Returns a list of (name, version, missing_arch, too_new): missing_arch if a file does
    not contain arch, too_new if a slice requires a newer macOS than min_macos."""
    target = version_tuple(min_macos)
    result = []
    seen = set()
    for dist in importlib.metadata.distributions(path=[site_packages]):
        name = dist.metadata["Name"]
        if not name or name.lower() in seen:
            continue
        seen.add(name.lower())
        missing = too_new = False
        for f in dist.files or []:
            path = os.path.join(site_packages, f)
            if os.path.islink(path) or not os.path.isfile(path) or not is_macho(path):
                continue
            file_archs = archs(path)
            # libraries bundled by delocate (.dylibs) may have different names per
            # architecture: a missing architecture is only checked for the other files
            if arch not in file_archs and "/.dylibs/" not in "/" + str(f).replace(os.sep, "/"):
                missing = True
            for a in file_archs:
                m = minos(path, a)
                if m and m > target:
                    too_new = True
        if missing or too_new:
            result.append((name, dist.version, missing, too_new))
    return sorted(result, key=lambda x: x[0].lower())


def download_wheel(spec, arch, min_macos, dest):
    """pip download of the wheel of spec for arch (macOS <= min_macos); the wheel or None."""
    pyver = f"{sys.version_info.major}{sys.version_info.minor}"
    platform_args = []
    for tag in platform_tags(arch, min_macos):
        platform_args += ["--platform", tag]
    shutil.rmtree(dest, ignore_errors=True)
    cmd = [
        sys.executable, "-m", "pip", "download", "--disable-pip-version-check",
        "--no-deps", "--only-binary=:all:", "--implementation", "cp",
        "--python-version", pyver, "--abi", f"cp{pyver}", "--abi", "abi3",
        "--abi", "none", *platform_args, "-d", dest, spec,
    ]
    if subprocess.run(cmd).returncode != 0:
        return None
    wheels = [w for w in os.listdir(dest) if w.endswith(".whl")]
    return os.path.join(dest, wheels[0]) if len(wheels) == 1 else None


def wheel_version(wheel):
    return os.path.basename(wheel).split("-")[1]


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--arch", required=True, help="architecture to add, e.g. x86_64")
    parser.add_argument("--min-macos", required=True, help="deployment target, e.g. 14.4")
    parser.add_argument("--stage", required=True, help="empty working directory")
    parser.add_argument("--cmake", required=True, help="cmake executable")
    parser.add_argument("--merge-script", required=True, help="external_lipo_merge.cmake")
    parser.add_argument("--site-packages", default=sysconfig.get_paths()["purelib"])
    parser.add_argument("--strict", action="store_true", help="fail if a wheel is missing")
    args = parser.parse_args()

    primary = platform.machine()
    if primary == args.arch:
        print(f"Python runs as {args.arch}: nothing to do")
        return 0
    site_packages = os.path.realpath(args.site_packages)
    dists = scan_distributions(site_packages, args.arch, args.min_macos)
    if not dists:
        print(f"All pip packages contain {args.arch} and support macOS {args.min_macos}")
        return 0

    shutil.rmtree(args.stage, ignore_errors=True)
    wheel_dir = os.path.join(args.stage, "wheels")
    stage_site = os.path.join(args.stage, "site-packages")
    os.makedirs(wheel_dir)
    os.makedirs(stage_site)

    failed = []
    for name, version, missing, too_new in dists:
        dest = os.path.join(wheel_dir, name)
        wheel = None
        if not too_new:
            print(f"-- {name} {version}: downloading the wheel for {args.arch}", flush=True)
            wheel = download_wheel(f"{name}=={version}", args.arch, args.min_macos, dest)
        if wheel is None:
            # the newest older version with wheels for both architectures and min_macos
            reason = f"requires macOS > {args.min_macos}" if too_new else f"no {args.arch} wheel"
            print(f"-- {name} {version}: {reason}, searching an older version", flush=True)
            wheel = download_wheel(f"{name}<{version}", args.arch, args.min_macos, dest)
            primary_wheel = None
            if wheel is not None:
                older = wheel_version(wheel)
                primary_wheel = download_wheel(
                    f"{name}=={older}", primary, args.min_macos, dest + "-" + primary)
            if wheel is None or primary_wheel is None:
                failed.append(f"{name} {version}")
                continue
            print(f"-- {name}: installing {older} instead of {version}", flush=True)
            result = subprocess.run([
                sys.executable, "-m", "pip", "install", "--disable-pip-version-check",
                "--no-deps", "--force-reinstall", primary_wheel])
            if result.returncode != 0:
                failed.append(f"{name} {version}")
                continue
        if wheel.endswith("-none-any.whl"):
            # only a pure Python wheel for ARCH (e.g. mypyc compiled packages like pytokens):
            # the installed extension modules would be imported instead of the .py files,
            # so the pure wheel replaces the installed one for all architectures
            print(f"-- {name}: installing the pure Python wheel for all architectures",
                  flush=True)
            result = subprocess.run([
                sys.executable, "-m", "pip", "install", "--disable-pip-version-check",
                "--no-deps", "--force-reinstall", wheel])
            if result.returncode != 0:
                failed.append(f"{name} {version}")
            continue
        with zipfile.ZipFile(wheel) as z:
            for member in z.namelist():
                top = member.split("/", 1)[0]
                # the metadata (RECORD with hashes) of the installed wheel is kept
                if top.endswith(".dist-info") or top.endswith(".data"):
                    continue
                z.extract(member, stage_site)
            # zipfile does not restore the permissions: executables of the wheel
            for info in z.infolist():
                mode = (info.external_attr >> 16) & 0o777
                target = os.path.join(stage_site, info.filename)
                if mode and os.path.isfile(target):
                    os.chmod(target, mode)

    print(f"-- merging the {args.arch} wheels into {site_packages}", flush=True)
    result = subprocess.run([
        args.cmake, f"-DINSTALL_DIR={site_packages}", f"-DSTAGE_DIR={stage_site}",
        f"-DARCH={args.arch}", f"-DPRIMARY_ARCH={primary}", "-P", args.merge_script,
    ])
    if result.returncode != 0:
        return result.returncode
    shutil.rmtree(args.stage, ignore_errors=True)

    if failed:
        msg = (f"No wheels for {args.arch} and {primary} (macOS <= {args.min_macos}) for: "
               + ", ".join(failed) + ". These packages stay unchanged.")
        if args.strict:
            print("ERROR: " + msg, file=sys.stderr)
            return 1
        print("WARNING: " + msg, file=sys.stderr)
    return 0


if __name__ == "__main__":
    sys.exit(main())
