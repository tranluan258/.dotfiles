"""Collects the Java classpath of Bazel targets so nvim can write Eclipse projects for jdtls."""

_ATTRS = ["deps", "exports", "runtime_deps"]

NvimJdtlsInfo = provider(fields = ["files"])

def _is_external(f):
    return f.owner != None and f.owner.workspace_name != ""

def _impl(target, ctx):
    trans = []
    for attr in _ATTRS:
        for dep in getattr(ctx.rule.attr, attr, None) or []:
            if type(dep) == "Target" and NvimJdtlsInfo in dep:
                trans.append(dep[NvimJdtlsInfo].files)

    if JavaInfo not in target:
        return [NvimJdtlsInfo(files = depset(transitive = trans)), OutputGroupInfo(nvim_jdtls = depset(transitive = trans))]

    info = target[JavaInfo]
    main = target.label.workspace_name == ""

    srcs = []
    gen_srcs = []
    generated = False
    for s in getattr(ctx.rule.attr, "srcs", None) or []:
        if type(s) != "Target":
            continue
        for f in s.files.to_list():
            if f.extension == "java" and f.is_source:
                srcs.append(f.path)
            elif f.extension in ["java", "srcjar"]:
                generated = True
                gen_srcs.append(f)
    is_project = main and len(srcs) > 0 and not generated

    deps = []
    for attr in _ATTRS:
        for dep in getattr(ctx.rule.attr, attr, None) or []:
            if type(dep) == "Target" and JavaInfo in dep:
                deps.append(str(dep.label))

    jars = [o.class_jar for o in info.java_outputs if o.class_jar]
    srcjars = info.source_jars

    # Jars this project gets through toolchains rather than deps (e.g. protobuf runtime).
    ext = []
    if is_project:
        ext = [f for f in info.transitive_runtime_jars.to_list() if _is_external(f)]
        ext += [f for f in info.transitive_compile_time_jars.to_list() if _is_external(f)]
        ext += [f for f in info.transitive_source_jars.to_list() if _is_external(f)]

    out = ctx.actions.declare_file(target.label.name + ".nvim_jdtls.json")
    ctx.actions.write(out, json.encode({
        "label": str(target.label),
        "package": target.label.package if main else None,
        "project": is_project,
        "srcs": srcs,
        "gen_srcs": [f.path for f in gen_srcs],
        "deps": deps,
        "jars": [f.path for f in jars],
        "srcjars": [f.path for f in srcjars],
        "ext": [f.path for f in ext],
    }))

    direct = [out] + ext
    if not is_project:
        # gen_srcs are built even if javac fails, so sync.py can compile them itself (macOS case clashes).
        direct += jars + srcjars + (gen_srcs if main else [])
    files = depset(direct, transitive = trans)
    return [NvimJdtlsInfo(files = files), OutputGroupInfo(nvim_jdtls = files)]

nvim_jdtls_aspect = aspect(
    implementation = _impl,
    attr_aspects = _ATTRS,
)
