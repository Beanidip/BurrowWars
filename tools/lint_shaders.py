#!/usr/bin/env python3
"""Shader and scene linter for Burrow Wars (Godot 4, Compatibility renderer).

    python3 tools/lint_shaders.py            lint the project; exit 1 on any new problem
    python3 tools/lint_shaders.py --update   rewrite the list of known problems (the baseline)
    python3 tools/lint_shaders.py FILE...    lint only these files

It reads every .gdshader and .gdshaderinc, and the shader code written inside
.tscn and .tres files, and flags:

  godot3-screen      SCREEN_TEXTURE: Godot 3. Declare
                     `uniform sampler2D screen_tex : hint_screen_texture;` instead.
  godot3-depth       DEPTH_TEXTURE: Godot 3. Declare a sampler with hint_depth_texture.
  canvas-depth       hint_depth_texture in a canvas_item shader: there is no depth
                     texture in 2D on the Compatibility renderer.
  opaque-discard     `discard` in a spatial shader that never writes ALPHA. Write
                     ALPHA and ALPHA_SCISSOR_THRESHOLD instead (an alpha scissor).
  color-hint         a vec3 / vec4 uniform named like a colour (color, colour, tint,
                     albedo, rgb, fill, haze, glow, ink) with no `: source_color`.
  compute            a compute shader (#[compute] in a .glsl file): not on Compatibility.

Problems already in the project when the linter was added are listed in
tools/shader_lint_baseline.txt, one `path:rule:name` a line. They are printed
as "known" and do not fail the run; anything new does. Fix one, run --update,
and the list gets shorter. A baseline line that no longer matches anything is
reported too, so the list cannot go stale.

No Godot needed; it runs in well under a second. tools/check.sh runs it first.
"""
import os
import re
import sys

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
BASELINE = os.path.join(ROOT, "tools", "shader_lint_baseline.txt")
SKIP_DIRS = {".git", ".godot", "build", "node_modules"}
COLOR_NAME = re.compile(r"(color|colour|tint|albedo|rgb|fill|haze|glow|ink)", re.I)
UNIFORM = re.compile(r"^\s*(?:global\s+|instance\s+)?uniform\s+(vec3|vec4)\s+(\w+)\s*([^;]*);", re.M)
EMBEDDED = re.compile(r'^code = "((?:[^"\\]|\\.)*)"', re.M | re.S)


def strip_comments(code):
    """Blank out comments, keeping every newline so line numbers hold."""
    def blank(m):
        return re.sub(r"[^\n]", " ", m.group(0))
    code = re.sub(r"/\*.*?\*/", blank, code, flags=re.S)
    return re.sub(r"//[^\n]*", blank, code)


def line_of(code, pos):
    return code.count("\n", 0, pos) + 1


def lint_code(code, first_line=1, is_include=False):
    """Yield (line, rule, name, message) for one shader's source."""
    src = strip_comments(code)
    kind = re.search(r"\bshader_type\s+(\w+)", src)
    kind = kind.group(1) if kind else ""
    for m in re.finditer(r"\bSCREEN_TEXTURE\b", src):
        yield (first_line + line_of(src, m.start()) - 1, "godot3-screen", "SCREEN_TEXTURE",
               "SCREEN_TEXTURE is Godot 3: declare `uniform sampler2D screen_tex : hint_screen_texture;`")
    for m in re.finditer(r"\bDEPTH_TEXTURE\b", src):
        yield (first_line + line_of(src, m.start()) - 1, "godot3-depth", "DEPTH_TEXTURE",
               "DEPTH_TEXTURE is Godot 3: declare a sampler with `hint_depth_texture`")
    if kind == "canvas_item":
        for m in re.finditer(r"\bhint_depth_texture\b", src):
            yield (first_line + line_of(src, m.start()) - 1, "canvas-depth", "hint_depth_texture",
                   "no depth texture in a canvas_item shader on the Compatibility renderer")
    if kind == "spatial" and not re.search(r"\bALPHA\s*[-+*/]?=", src):
        for m in re.finditer(r"\bdiscard\b", src):
            yield (first_line + line_of(src, m.start()) - 1, "opaque-discard", "discard",
                   "`discard` in an opaque spatial shader: write ALPHA and ALPHA_SCISSOR_THRESHOLD instead")
    if kind != "" or is_include:
        for m in UNIFORM.finditer(src):
            name, rest = m.group(2), m.group(3)
            if COLOR_NAME.search(name) and "source_color" not in rest:
                yield (first_line + line_of(src, m.start(2)) - 1, "color-hint", name,
                       "colour uniform `%s` has no `: source_color`" % name)


def lint_file(path):
    rel = os.path.relpath(path, ROOT).replace(os.sep, "/")
    try:
        with open(path, encoding="utf-8", errors="replace") as f:
            text = f.read()
    except OSError as e:
        yield (rel, 0, "unreadable", "", str(e))
        return
    if path.endswith((".gdshader", ".gdshaderinc")):
        for line, rule, name, msg in lint_code(text, 1, path.endswith(".gdshaderinc")):
            yield (rel, line, rule, name, msg)
    elif path.endswith(".glsl"):
        if "#[compute]" in text:
            yield (rel, line_of(text, text.index("#[compute]")), "compute", "compute",
                   "compute shaders do not run on the Compatibility renderer")
    elif path.endswith((".tscn", ".tres")):
        for m in EMBEDDED.finditer(text):
            code = m.group(1).replace('\\"', '"').replace("\\\\", "\\")
            if "shader_type" not in code:
                continue
            for line, rule, name, msg in lint_code(code, line_of(text, m.start(1))):
                yield (rel, line, rule, name, msg)


def project_files():
    for base, dirs, files in os.walk(ROOT):
        dirs[:] = sorted(d for d in dirs if d not in SKIP_DIRS)
        for name in sorted(files):
            if name.endswith((".gdshader", ".gdshaderinc", ".glsl", ".tscn", ".tres")):
                yield os.path.join(base, name)


def key(found):
    rel, _line, rule, name, _msg = found
    return "%s:%s:%s" % (rel, rule, name)


def read_baseline():
    if not os.path.exists(BASELINE):
        return set()
    with open(BASELINE, encoding="utf-8") as f:
        return {ln.strip() for ln in f if ln.strip() and not ln.startswith("#")}


SELF_TEST = [
    # (shader source, the rules it must raise)
    ("shader_type canvas_item;\nvoid fragment() { COLOR = texture(SCREEN_TEXTURE, SCREEN_UV); }", {"godot3-screen"}),
    ("shader_type spatial;\nvoid fragment() { float d = texture(DEPTH_TEXTURE, SCREEN_UV).r; }", {"godot3-depth"}),
    ("shader_type canvas_item;\nuniform sampler2D d : hint_depth_texture;", {"canvas-depth"}),
    ("shader_type spatial;\nvoid fragment() { if (UV.x > 0.5) { discard; } }", {"opaque-discard"}),
    ("shader_type spatial;\nuniform vec3 rim_color = vec3(1.0);\nuniform vec4 tint;", {"color-hint"}),
    # ...and what must pass clean
    ("shader_type canvas_item;\nuniform sampler2D screen_tex : hint_screen_texture;\n// SCREEN_TEXTURE was Godot 3", set()),
    ("shader_type spatial;\nuniform vec3 rim_color : source_color = vec3(1.0);\nuniform vec3 warmth;", set()),
    ("shader_type spatial;\nvoid fragment() { ALPHA = 1.0; ALPHA_SCISSOR_THRESHOLD = 0.5; if (UV.x > 0.5) { discard; } }", set()),
    ("shader_type spatial;\nuniform sampler2D d : hint_depth_texture;", set()),
]


def self_test():
    bad = 0
    for code, want in SELF_TEST:
        got = {rule for _line, rule, _name, _msg in lint_code(code)}
        if got != want:
            bad += 1
            print("ERROR: lint self-test: wanted %s, got %s, for:\n%s" % (sorted(want), sorted(got), code))
    return bad


def main(argv):
    if self_test():
        return 1
    update = "--update" in argv
    if "-h" in argv or "--help" in argv:
        print(__doc__)
        return 0
    paths = [os.path.abspath(a) for a in argv if not a.startswith("-")]
    whole_project = not paths
    found = []
    count = 0
    for path in (paths or project_files()):
        count += 1
        found.extend(lint_file(path))
    if update:
        keys = sorted({key(f) for f in found})
        with open(BASELINE, "w", encoding="utf-8") as f:
            f.write("# Shader lint problems that were in the project before the linter was (tools/lint_shaders.py).\n")
            f.write("# One `path:rule:name` a line. Fix one, then run `python3 tools/lint_shaders.py --update`.\n")
            f.write("# Never add a line by hand to get a new shader past the gate.\n")
            for k in keys:
                f.write(k + "\n")
        print("shader lint: wrote %d known problems to %s" % (len(keys), os.path.relpath(BASELINE, ROOT)))
        return 0
    known = read_baseline()
    new = [f for f in found if key(f) not in known]
    old = [f for f in found if key(f) in known]
    stale = sorted(known - {key(f) for f in found}) if whole_project else []
    for rel, line, rule, _name, msg in new:
        print("ERROR: %s:%d: [%s] %s" % (rel, line, rule, msg))
    for k in stale:
        print("ERROR: tools/shader_lint_baseline.txt lists `%s`, which is fixed or gone: run tools/lint_shaders.py --update" % k)
    print("shader lint: %d files, %d new, %d known (tools/shader_lint_baseline.txt)%s" % (
        count, len(new), len(old), ", %d stale baseline lines" % len(stale) if stale else ""))
    return 1 if new or stale else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
