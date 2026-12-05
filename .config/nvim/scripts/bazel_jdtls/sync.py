#!/usr/bin/env python3
"""Generate Eclipse .project/.classpath files from a Bazel workspace so jdtls can load it.

One Eclipse project per Bazel package that owns hand-written .java sources. In-repo deps
become project references (go-to-definition lands in source); everything else (maven,
generated proto/grpc code) becomes a jar entry, with -sources.jar attached when Bazel
fetched one.

Usage: sync.py [--repo DIR] [--no-build] [TARGET_PATTERN ...]   (default: //...)
"""

import argparse
import json
import os
import re
import shutil
import glob
import zipfile
import subprocess
import sys
from xml.sax.saxutils import quoteattr

HERE = os.path.dirname(os.path.abspath(__file__))
ASPECT_REPO = os.path.join(HERE, "repo")
MANIFEST = ".nvim-jdtls-projects"
OUT_DIR = ".jdtls-bin"
EXCLUDES = [".project", ".classpath", ".settings/", ".factorypath", OUT_DIR + "/", MANIFEST]
JRE = "org.eclipse.jdt.launching.JRE_CONTAINER/org.eclipse.jdt.internal.debug.ui.launcher.StandardVMType/JavaSE-21"
PKG_RE = re.compile(r"^\s*package\s+([\w.]+)\s*;", re.M)


def log(msg):
    print(f"[bazel-jdtls] {msg}", file=sys.stderr, flush=True)


def find_root(start):
    d = os.path.abspath(start)
    while d != "/":
        if os.path.exists(os.path.join(d, "MODULE.bazel")) or os.path.exists(os.path.join(d, "WORKSPACE")):
            return d
        d = os.path.dirname(d)
    sys.exit("no Bazel workspace (MODULE.bazel/WORKSPACE) above " + start)


def bazel_env():
    env = dict(os.environ)
    # genrules call `jar`; on macOS /usr/bin/jar is a stub that fails without a registered JRE.
    if env.get("JAVA_HOME"):
        env["PATH"] = os.path.join(env["JAVA_HOME"], "bin") + os.pathsep + env.get("PATH", "")
    return env


def bazel(root, *args, capture=False):
    cmd = ["bazel", *args]
    if capture:
        return subprocess.run(cmd, cwd=root, env=bazel_env(), check=True, text=True, stdout=subprocess.PIPE).stdout
    return subprocess.run(cmd, cwd=root, env=bazel_env()).returncode


def collect_records(bazel_bin):
    records = {}
    for dirpath, dirnames, filenames in os.walk(bazel_bin):
        # Skip runfiles trees and the like, they only hold copies.
        dirnames[:] = [d for d in dirnames if not d.endswith(".runfiles") and not d.startswith("_")]
        for f in filenames:
            if f.endswith(".nvim_jdtls.json"):
                with open(os.path.join(dirpath, f)) as fh:
                    r = json.load(fh)
                records[r["label"]] = r
    return records


def jar_key(path):
    b = os.path.basename(path)
    for p in ("processed_", "header_"):
        if b.startswith(p):
            b = b[len(p):]
    for s in ("-sources.jar", "-src.jar", "_src.jar", ".srcjar", ".jar"):
        if b.endswith(s):
            return b[: -len(s)]
    return b


def source_root(abs_file, cache):
    d = os.path.dirname(abs_file)
    if d in cache:
        return cache[d]
    root = d
    try:
        with open(abs_file, encoding="utf-8", errors="ignore") as fh:
            m = PKG_RE.search(fh.read(8192))
        if m:
            suffix = os.path.join(*m.group(1).split("."))
            if d.endswith(os.sep + suffix):
                root = d[: -len(suffix) - 1]
    except OSError:
        pass
    cache[d] = root
    return root


def project_name(pkg):
    return pkg.replace("/", ".")


CHANGED = []


def write_if_changed(path, content):
    try:
        with open(path) as fh:
            if fh.read() == content:
                return
    except OSError:
        pass
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w") as fh:
        fh.write(content)
    CHANGED.append(path)


def ensure_git_excludes(root):
    path = os.path.join(root, ".git", "info", "exclude")
    if not os.path.isdir(os.path.dirname(path)):
        return
    existing = open(path).read().splitlines() if os.path.exists(path) else []
    missing = [e for e in EXCLUDES if e not in existing]
    if missing:
        with open(path, "a") as fh:
            fh.write("\n# nvim jdtls (scripts/bazel_jdtls)\n" + "\n".join(missing) + "\n")


def dep_jars(records, labels, resolve):
    """Jars of every non-project target reachable from labels (compile classpath)."""
    out, seen, stack = [], set(), list(labels)
    while stack:
        lbl = stack.pop()
        if lbl in seen or lbl not in records:
            continue
        seen.add(lbl)
        r = records[lbl]
        if not r["project"]:
            out += [resolve(j) for j in r["jars"]]
        stack.extend(r["deps"])
    return out


def regen_quarkus_srcjar(root, srcjar, out):
    """quarkus_grpc_gen (tools/quarkus-grpc-gen.bzl) writes protoc + grpc + mutiny output into one
    directory, so on a case-insensitive disk FooService.java (mutiny) overwrites Fooservice.java
    (protoc) and the srcjar is broken. Re-run the genrule's own command (from aquery, so the tool
    paths match) with quarkus-grpc-gen-zip.sh, which writes each generator to a zip, then merge."""
    m = re.match(r"bazel-out/[^/]+/bin/(.+)/([^/]+)_gen\.srcjar$", srcjar)
    if not m:
        return False
    label = f"//{m.group(1)}:{m.group(2)}"
    try:
        aq = json.loads(bazel(root, "aquery", f"mnemonic(Genrule, {label})", "--output=jsonproto", capture=True))
        cmd = aq["actions"][0]["arguments"][-1]
    except Exception as e:  # noqa: BLE001
        log(f"{label}: aquery failed ({e})")
        return False
    script = os.path.join(HERE, "quarkus-grpc-gen-zip.sh")
    cmd, n1 = re.subn(r'SCRIPT="[^"\n]*quarkus-grpc-gen\.sh"', f'SCRIPT="{script}"', cmd)
    cmd, n2 = re.subn(r"jar cf \S+ -C \"\$GENDIR\" \.", 'echo "$GENDIR" > "$NVIM_JDTLS_GENDIR_OUT"; GENDIR=', cmd)
    cmd = re.sub(r'mkdir -p "\$\(dirname [^\n]*\)"\n', "", cmd)
    if not (n1 and n2):
        log(f"{label}: genrule command has an unexpected shape, cannot regenerate")
        return False
    gendir_file = out + ".gendir"
    env = bazel_env()
    env["NVIM_JDTLS_GENDIR_OUT"] = gendir_file
    # `rm -rf $GENDIR` at the end now removes nothing (GENDIR= was cleared), we merge then clean up.
    res = subprocess.run(["/bin/bash", "-c", cmd], cwd=bazel(root, "info", "execution_root", capture=True).strip(),
                         env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    if res.returncode != 0 or not os.path.exists(gendir_file):
        log(f"{label}: regenerating sources failed:\n{res.stdout[-1500:]}")
        return False
    gendir = open(gendir_file).read().strip()
    os.makedirs(os.path.dirname(out), exist_ok=True)
    with zipfile.ZipFile(out + ".tmp", "w", zipfile.ZIP_DEFLATED) as dst:
        names = set()
        for z in sorted(glob.glob(os.path.join(gendir, "*.zip"))):
            with zipfile.ZipFile(z) as src:
                for e in src.infolist():
                    if e.filename not in names and not e.is_dir():
                        names.add(e.filename)
                        dst.writestr(e.filename, src.read(e))
    os.replace(out + ".tmp", out)
    shutil.rmtree(gendir, ignore_errors=True)
    os.remove(gendir_file)
    log(f"{label}: regenerated {len(names)} sources case-safely")
    return True


def compile_missing_jars(root, records, resolve):
    """Bazel couldn't build some generated-code jars (on macOS: FooService vs
    Fooservice clash on a case-insensitive disk). Compile their generated sources in memory
    instead, cached under ~/.cache/nvim/bazel_jdtls until the sources change."""
    cache = os.path.join(os.path.expanduser("~/.cache/nvim/bazel_jdtls"), os.path.basename(root))
    java = os.path.join(os.environ["JAVA_HOME"], "bin", "java") if os.environ.get("JAVA_HOME") else "java"
    pending = [
        r for r in records.values()
        if not r["project"] and r.get("gen_srcs") and any(not os.path.exists(resolve(j)) for j in r["jars"])
    ]
    # Repeat so a fallback target that depends on another one compiles after it.
    while pending:
        progress, failed = False, []
        for r in pending:
            name = re.sub(r"[^\w.-]", "_", r["label"].lstrip("@/"))
            srcs = []
            for p in r["gen_srcs"]:
                fixed = os.path.join(cache, name, "fixed-" + os.path.basename(p))
                if os.path.exists(fixed) and os.path.exists(resolve(p)) and os.path.getmtime(fixed) >= os.path.getmtime(resolve(p)):
                    srcs.append(fixed)
                elif sys.platform == "darwin" and regen_quarkus_srcjar(root, p, fixed):
                    srcs.append(fixed)
                else:
                    srcs.append(resolve(p))
            if not all(os.path.exists(p) for p in srcs):
                log(f"{r['label']}: generated sources missing, skipped")
                continue
            cp = [j for j in dep_jars(records, r["deps"], resolve) if os.path.exists(j)]
            out = os.path.join(cache, name, jar_key(srcs[0]) + ".jar")
            newest = max(os.path.getmtime(p) for p in srcs)
            if not (os.path.exists(out) and os.path.getmtime(out) >= newest):
                os.makedirs(os.path.dirname(out), exist_ok=True)
                cp_file = out + ".classpath"
                with open(cp_file, "w") as fh:
                    fh.write("\n".join(cp) + "\n")
                log(f"{r['label']}: bazel jar missing, compiling generated sources in memory")
                res = subprocess.run([java, os.path.join(HERE, "MemJavac.java"), out, cp_file, *srcs],
                                     stderr=subprocess.PIPE, text=True)
                os.remove(cp_file)
                if res.returncode != 0:
                    # Maybe it needs another fallback jar from this round: retry next round.
                    r["_err"] = res.stderr[-2000:]
                    failed.append(r)
                    continue
            r["jars"] = [out]
            r["srcjars"] = [p for p in srcs if p.endswith(".srcjar")]
            progress = True
        if not progress:
            for r in failed:
                log(f"{r['label']}: fallback compile failed:\n{r.get('_err', '')}")
            break
        pending = failed


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--repo", default=os.getcwd())
    ap.add_argument("--no-build", action="store_true", help="reuse aspect output from the last sync")
    ap.add_argument("targets", nargs="*", default=["//..."])
    a = ap.parse_args()

    root = find_root(a.repo)
    os.chdir(root)

    if not a.no_build:
        log(f"bazel build {' '.join(a.targets)} (aspect)")
        rc = bazel(
            root,
            "build",
            "--keep_going",
            f"--inject_repository=nvim_jdtls={ASPECT_REPO}",
            "--aspects=@nvim_jdtls//:aspect.bzl%nvim_jdtls_aspect",
            "--output_groups=nvim_jdtls",
            "--",
            *a.targets,
        )
        if rc != 0:
            log(f"bazel exited {rc}: some targets failed, their jars may be missing (continuing)")

    info = dict(
        line.split(": ", 1)
        for line in bazel(root, "info", "execution_root", "output_base", "bazel-bin", capture=True).splitlines()
        if ": " in line
    )
    execroot, output_base = info["execution_root"], info["output_base"]

    def resolve(p):
        if p.startswith("external/"):
            return os.path.join(output_base, p)
        return os.path.join(execroot, p)

    records = collect_records(info["bazel-bin"])
    log(f"{len(records)} java targets")

    compile_missing_jars(root, records, resolve)

    # package -> project data
    projects = {}
    for r in records.values():
        if r["project"] and r["package"]:
            projects.setdefault(r["package"], []).append(r)

    root_cache = {}
    generated = []
    for pkg, recs in sorted(projects.items()):
        pkg_dir = os.path.join(root, pkg)
        src_roots = set()
        for r in recs:
            for s in r["srcs"]:
                sr = source_root(os.path.join(root, s), root_cache)
                if sr == pkg_dir or sr.startswith(pkg_dir + os.sep):
                    src_roots.add(os.path.relpath(sr, pkg_dir))

        refs, jars, srcjars = set(), {}, {}

        def add_jar(path):
            ap_ = resolve(path)
            jars.setdefault(jar_key(path), ap_)

        def add_srcjar(path):
            srcjars.setdefault(jar_key(path), resolve(path))

        # Walk the dep graph of every target in this package.
        seen, stack = set(), [r["label"] for r in recs]
        while stack:
            lbl = stack.pop()
            if lbl in seen:
                continue
            seen.add(lbl)
            r = records.get(lbl)
            if r is None:
                continue
            if r["project"]:
                if r["package"] != pkg:
                    refs.add(r["package"])
            else:
                for j in r["jars"]:
                    add_jar(j)
                for j in r["srcjars"]:
                    add_srcjar(j)
            stack.extend(r["deps"])
        for r in recs:
            for p in r["ext"]:
                (add_srcjar if p.endswith(("-sources.jar", "-src.jar", ".srcjar")) else add_jar)(p)

        refs.discard(pkg)
        refs &= projects.keys()

        cp = ['<?xml version="1.0" encoding="UTF-8"?>', "<classpath>"]
        for sr in sorted(src_roots):
            if "/test/" in f"/{sr}/":
                cp.append(
                    f'\t<classpathentry kind="src" path={quoteattr(sr)} output="{OUT_DIR}/test">'
                    '<attributes><attribute name="test" value="true"/></attributes></classpathentry>'
                )
            else:
                cp.append(f"\t<classpathentry kind=\"src\" path={quoteattr(sr)}/>")
        for ref in sorted(refs):
            cp.append(f'\t<classpathentry kind="src" path={quoteattr("/" + project_name(ref))} combineaccessrules="false"/>')
        for key, jar in sorted(jars.items()):
            src = srcjars.get(key)
            extra = f" sourcepath={quoteattr(src)}" if src else ""
            cp.append(f"\t<classpathentry kind=\"lib\" path={quoteattr(jar)}{extra}/>")
        cp.append(f'\t<classpathentry kind="con" path="{JRE}"/>')
        cp.append(f'\t<classpathentry kind="output" path="{OUT_DIR}/main"/>')
        cp.append("</classpath>\n")

        project = f"""<?xml version="1.0" encoding="UTF-8"?>
<projectDescription>
\t<name>{project_name(pkg)}</name>
\t<comment>generated by nvim scripts/bazel_jdtls from //{pkg}</comment>
\t<projects></projects>
\t<buildSpec><buildCommand><name>org.eclipse.jdt.core.javabuilder</name><arguments></arguments></buildCommand></buildSpec>
\t<natures><nature>org.eclipse.jdt.core.javanature</nature></natures>
</projectDescription>
"""
        prefs = "\n".join(
            [
                "eclipse.preferences.version=1",
                "org.eclipse.jdt.core.compiler.codegen.targetPlatform=21",
                "org.eclipse.jdt.core.compiler.compliance=21",
                "org.eclipse.jdt.core.compiler.source=21",
                "org.eclipse.jdt.core.compiler.release=enabled",
                "org.eclipse.jdt.core.compiler.processAnnotations=disabled",
                "org.eclipse.jdt.core.circularClasspath=warning",
                "org.eclipse.jdt.core.incompleteClasspath=warning",
                "",
            ]
        )
        write_if_changed(os.path.join(pkg_dir, ".project"), project)
        write_if_changed(os.path.join(pkg_dir, ".classpath"), "\n".join(cp))
        write_if_changed(os.path.join(pkg_dir, ".settings", "org.eclipse.jdt.core.prefs"), prefs)
        generated.append(pkg)

    # Remove projects from a previous sync whose package no longer has java sources.
    # Only a full sync knows the complete set; a partial one keeps earlier projects.
    manifest = os.path.join(root, MANIFEST)
    previous = set(open(manifest).read().split()) if os.path.exists(manifest) else set()
    if a.targets != ["//..."]:
        generated = sorted(previous | set(generated))
    else:
        for old in previous - set(generated):
            d = os.path.join(root, old)
            for f in (".project", ".classpath"):
                if os.path.exists(os.path.join(d, f)):
                    os.remove(os.path.join(d, f))
                    CHANGED.append(os.path.join(d, f))
            shutil.rmtree(os.path.join(d, ".settings"), ignore_errors=True)
            shutil.rmtree(os.path.join(d, OUT_DIR), ignore_errors=True)
    with open(manifest, "w") as fh:
        fh.write("\n".join(generated) + "\n")

    ensure_git_excludes(root)
    log(f"{len(generated)} Eclipse projects, {len(CHANGED)} files changed")
    # Machine-readable last line for nvim: restart jdtls only when something changed.
    print(f"CHANGED={len(CHANGED)}", flush=True)


if __name__ == "__main__":
    main()
