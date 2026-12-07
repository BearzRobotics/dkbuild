# SPDX-License-Identifier: MIT
# The last step of MitCad's tools/dev-env/build-cycles.sh (the python block), for the CPU device only: writes mitcad-cycles.cmake, which MitCad's configure includes
# to learn the compile definitions and options the Cycles libraries were built with and the list of the libraries. Arguments: compile_commands.json, the prefix the
# files are found at when installed, the OIDN root, the directory to write to (the package directory).
import json, os, shlex, sys
commands, prefix, oidn, outdir = sys.argv[1:5]
entry = next(e for e in json.load(open(commands)) if e["file"].endswith("src/session/session.cpp"))
args = shlex.split(entry["command"]) if "command" in entry else entry["arguments"]
defines = sorted({a[2:] for a in args if a.startswith("-D")})
options = [a for a in args if (a.startswith("-m") or a.startswith("-f")) and a != "-fPIC"]
libs = sorted(f for f in os.listdir(os.path.join(outdir, "lib")) if f.endswith(".a"))
with open(os.path.join(outdir, "mitcad-cycles.cmake"), "w") as f:
    f.write("# SPDX-License-Identifier: MIT\n# Written when the mitcad-cycles package was built: the Cycles build, for MitCad's cmake/Render.cmake.\n")
    f.write("set(MITCAD_CYCLES_ROOT \"%s\")\n" % prefix)
    f.write("set(MITCAD_OIDN_ROOT \"%s\")\n" % oidn)
    f.write("set(MITCAD_CYCLES_DEFINITIONS\n")
    for d in defines:
        f.write("  %s\n" % json.dumps(d))
    f.write(")\nset(MITCAD_CYCLES_OPTIONS\n")
    for o in options:
        f.write("  %s\n" % json.dumps(o))
    f.write(")\nset(MITCAD_CYCLES_DEVICES CPU)\nset(MITCAD_CYCLES_KERNELS\n)\nset(MITCAD_CYCLES_LIBRARIES\n")
    for l in libs:
        f.write("  \"${MITCAD_CYCLES_ROOT}/lib/%s\"\n" % l)
    f.write(")\n")
