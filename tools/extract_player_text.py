#!/usr/bin/env python3
"""Extract every piece of player-facing text from the game into one editable document.

    python3 tools/extract_player_text.py            # writes docs/PLAYER_TEXT.md
    python3 tools/extract_player_text.py --stdout   # prints it instead

Scans scripts/**/*.gd (plus project.godot and any .tscn `text = "..."`), pulls out the
string literals a player can see, and groups them by where they appear. Standard library
only. The heuristics are tuned to this codebase (UiKit calls, Match.toast / tell / notice,
the `"name"` / `"desc"` / `"blurb"` tables, `% [...]` format strings); see the RULES below.

Every entry is `- [file:line] (context) text`, so an edited copy can be applied back to
the code line by line. Placeholders (%d, %s, %.1f, {jump}) are kept exactly as written.
"""
from __future__ import annotations

import argparse
import datetime
import os
import re
import sys
from dataclasses import dataclass, field

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "docs", "PLAYER_TEXT.md")
try:
    import subprocess
    BRANCH = subprocess.run(["git", "-C", ROOT, "branch", "--show-current"],
                            capture_output=True, text=True).stdout.strip() or "unknown"
except OSError:
    BRANCH = "unknown"
DATE = datetime.date.today().isoformat()

# ---------------------------------------------------------------------------------------
# Sections, in document order.
# ---------------------------------------------------------------------------------------
S_WINDOW = "Window & title screen"
S_MENU = "Main menu"
S_SETUP = "Game Setup"
S_ONLINE = "Online / hosting / server list"
S_SETTINGS = "Settings & controls"
S_CUSTOM = "Customize Rat & achievements"
S_LOADING = "Loading screen"
S_TUTORIAL = "Tutorial"
S_HUD = "HUD (scoreboard, context card, hints, prompts)"
S_TOAST = "Sticky-note messages (toasts)"
S_HAND = "Hand notes (personal messages)"
S_SHOP = "Workshop, Pack & Manage Pockets (item names and descriptions)"
S_CLASSES = "Classes & abilities"
S_EXTRAS = "Extras & Modifiers"
S_ARENAS = "Arenas"
S_MODES = "Modes (Capture the Cheese, Moon Cheese, Cheese Express, Menagerie)"
S_PAUSE = "Pause menu, spectator & admin"
S_RESULTS = "Results screen, ribbons & career"
S_DIALOGS = "Dialogs & errors"
S_CREDITS = "Credits"
S_BOTS = "Bot names (appendix)"
S_OTHER = "Other"
SECTIONS = [S_WINDOW, S_MENU, S_SETUP, S_ONLINE, S_SETTINGS, S_CUSTOM, S_LOADING, S_TUTORIAL,
            S_HUD, S_TOAST, S_HAND, S_SHOP, S_CLASSES, S_EXTRAS, S_ARENAS, S_MODES, S_PAUSE,
            S_RESULTS, S_DIALOGS, S_CREDITS, S_BOTS, S_OTHER]

# ---------------------------------------------------------------------------------------
# Files that never show text to a player (dev rigs, logging, shaders, pure data plumbing).
# ---------------------------------------------------------------------------------------
SKIP_FILES = {
    "scripts/core/log.gd", "scripts/core/prof.gd", "scripts/ui/shader_probe.gd",
    "scripts/ui/visual_bench.gd", "scripts/net/status_server.gd", "scripts/net/net_codec.gd",
    "scripts/ui/icon_sheet.gd", "scripts/ui/icons.gd", "scripts/match/fx_sheets.gd",
}

# ---------------------------------------------------------------------------------------
# Calls whose string arguments are never on screen.
# ---------------------------------------------------------------------------------------
SKIP_CALLS = re.compile(r"""(?x)^(
    print|prints|printerr|printraw|print_debug|print_rich|push_warning|push_error|assert|
    Log\.\w+|_log|log|Prof\.\w+|
    preload|load|ResourceLoader\.\w+|FileAccess\.\w+|DirAccess\.\w+|\w*\.open|
    emit_signal|is_connected|has_signal|
    set_deferred|has_method|get_node|get_node_or_null|has_node|find_child|find_children|
    \w*get_meta|\w*set_meta|\w*has_meta|remove_meta|
    add_theme_\w+|remove_theme_\w+|get_theme_\w+|has_theme_\w+|set_\w*override|
    \w*\.set_color|\w*\.set_constant|\w*\.set_font\w*|\w*\.set_stylebox|\w*\.set_icon|set_type_variation|
    Config\.\w+|get_value|set_value|has_value|get_setting|set_setting|has_setting|
    key_name|pad_name|button_name|action_name|key_label|glyph|_glyph\w*|
    is_action\w*|action_\w+|InputMap\.\w+|Input\.\w+|
    UiKit\.paper|UiKit\.tex|UiKit\.skin|UiKit\.deco|UiKit\.flag|UiKit\.tape|paper|tex|_tex|skin|
    Sfx\.\w+|play|_play|fx\.emit|_fx|spawn_fx|
    tween_property|tween_method|tween_callback|
    get_environment|set_environment|has_environment|OS\.\w+|Engine\.\w+|ClassDB\.\w+|
    JSON\.\w+|str_to_var|var_to_str|
    begins_with|ends_with|contains|containsn|find|findn|rfind|count|split|rsplit|
    trim_prefix|trim_suffix|lstrip|rstrip|strip_edges|erase|has|get_slice|
    HTTPRequest|request|_http\w*|_get_json|add_task|\w*add_task|WorkerThreadPool\.\w+|
    add_to_group|is_in_group|remove_from_group|get_tree|get_nodes_in_group|
    Image\.\w+|load_from_file|save_png|save_\w+|
    _set_bus|set_bus\w*|AudioServer\.\w+|get_bus_index|
    StringName|NodePath|Expression|@\w+
)$""")

LOG_CALLS = re.compile(r"^(print\w*|printerr|push_warning|push_error|assert|Log\.\w+|Prof\.\w+|\w*_hitches\.append)$")

# `x.get("key", "fallback")`: the first argument is a key; the fallback may be text.
# (Matched against the last part of the callee: `r.cls.get` -> `get`.)
FIRST_ARG_KEY_CALLS = re.compile(r"^(get|has|erase|get_or_add|replace|replacen|set_item_tooltip)$")

# Functions that never put text on screen (shader warm-up, frame-log plumbing, logging).
SKIP_FUNCS = re.compile(r"^(_?warm\w*|_drop_warm|run_bench|_debug\w*|_?dump\w*|_log|_log_\w+|health_line|_health\w*)$")

# Top-level constants that hold ids, not text.
SKIP_DECLS = {"AUDIO_BUSES"}

# Files where only some kinds are on screen (the rest goes to a file or the console).
ONLY_KINDS = {
    "scripts/ui/frame_recorder.gd": {"label", "toast"},
    "scripts/net/dedicated_server.gd": {"toast", "hand note", "kick reason", "message to a player", "returned text"},
}

# Assignments whose right-hand side is never on screen.
SKIP_ASSIGN = re.compile(r"""(?x)(
    \.name|\bname|theme_type_variation|\.shader|\.code|_path|\bpath|\bfile|\.icon|
    \bid|_id|\bkind|\bmode|\baction|\bkey|\bkind|\bstate|\bstyle|\bphase|\bpage|\bhand|
    \bequipped|\bgear|\bcls|\bclass_name|\barena|\bsel|\bmeta|\bsignal|\bbus
)\s*[:]?=\s*$""")

GODOT_TYPES = set("""
Node Node2D Node3D Control Label Button LinkButton Panel PanelContainer VBoxContainer HBoxContainer
GridContainer MarginContainer CenterContainer ScrollContainer TextureRect ColorRect LineEdit TextEdit
CheckBox CheckButton OptionButton SpinBox HSlider VSlider ProgressBar RichTextLabel TabContainer
Camera3D SubViewport SubViewportContainer Timer Tween AudioStreamPlayer MeshInstance3D Sprite3D
Label3D OmniLight3D DirectionalLight3D WorldEnvironment Environment ItemList PopupMenu Window
AcceptDialog ConfirmationDialog FileDialog AspectRatioContainer HSeparator VSeparator Sprite2D
TabBar StyleBoxFlat StyleBoxTexture Theme Font FontFile SystemFont ImageTexture Image Resource
RefCounted Object Dictionary Array String PackedStringArray Vector2 Vector3 Color Shader ShaderMaterial
StandardMaterial3D Mesh ArrayMesh BoxMesh QuadMesh Area3D CollisionShape3D CharacterBody3D
StaticBody3D RigidBody3D GPUParticles3D CPUParticles3D AnimationPlayer HTTPRequest
font font_size font_color normal hover pressed disabled focus panel
""".split())

# Words that are ids in this codebase even when capitalised and alone.
ID_WORDS = {"OK", "GL", "TCP", "UDP", "HTTP", "JSON", "ENet", "WebSocket", "WebRTC", "BWMAP",
            "Escape"}

PLACEHOLDER = re.compile(r"%[-+ 0#]*\d*(?:\.\d+)?[sdifxXcvo%]|\{[a-z_0-9]*\}")
RESOURCE = re.compile(r"(res://|user://|https?://|\.(png|jpg|svg|gd|tscn|tres|wav|ogg|mp3|json|cfg|glb|gltf|"
                      r"obj|bwmap|txt|csv|log|ttf|otf|woff2?|import|ico|html|js|wasm|pck|zip|exe|x86_64)\b)")
IDISH = re.compile(r"^[a-z0-9_./:\-#%]*$")         # snake_case / lowercase / paths / props
BBCODE = re.compile(r"\[/?[a-z_]+(=[^\]]*)?\]")
ESCAPES = re.compile(r"\\(u[0-9a-fA-F]{4}|.)")
HEX = re.compile(r"^#?[0-9a-fA-F]{3,8}$")
SHADERISH = re.compile(r"(shader_type|uniform\s|void\s+(fragment|vertex|light)|render_mode|ALBEDO|TEXTURE)")

# A lone lowercase word is text only in a strong display context.
DISPLAY_FUNC = re.compile(r"(text|label|name|title|line|hint|caption|count|status|desc|blurb|why|reason|"
                          r"msg|message|tip|prompt|verb|word|note|say|tell|toast|chip|pill|badge|info|"
                          r"summary|describe|banner|header|stage|sub|qty)", re.I)


@dataclass
class Lit:
    file: str
    line: int
    col: int
    raw: str                 # the literal's source text between the quotes
    prefix: str              # source on the same line before the literal
    suffix: str              # source on the same line after the literal
    line_text: str
    callee: str              # innermost enclosing call, "" if none
    arg_index: int           # its argument position in that call
    bracket: str             # innermost open bracket: "(", "[", "{" or ""
    bracket_before: str      # source just before that bracket opened
    func: str                # enclosing func
    decl: str                # enclosing top-level const / var
    dict_key: str = ""       # the key, when this is a dictionary value
    kind: str = ""
    section: str = ""
    notes: list = field(default_factory=list)
    chain: list = field(default_factory=list)   # every enclosing call, outermost first


# ---------------------------------------------------------------------------------------
# GDScript tokenizer: string literals with their bracket context.
# ---------------------------------------------------------------------------------------
IDENT_TAIL = re.compile(r"([A-Za-z_][\w]*(?:\s*\.\s*[A-Za-z_]\w*)*)\s*$")


def scan_gd(rel: str, src: str) -> list[Lit]:
    lits: list[Lit] = []
    lines = src.split("\n")
    line_starts = [0]
    for ln in lines:
        line_starts.append(line_starts[-1] + len(ln) + 1)

    def pos_line(p: int) -> int:
        lo, hi = 0, len(line_starts) - 1
        while lo < hi:
            mid = (lo + hi + 1) // 2
            if line_starts[mid] <= p:
                lo = mid
            else:
                hi = mid - 1
        return lo  # 0-based

    # enclosing func / decl per line
    func_at, decl_at = [], []
    cur_func, cur_decl = "", ""
    for ln in lines:
        m = re.match(r"^(?:static\s+)?func\s+(\w+)", ln)
        if m:
            cur_func, cur_decl = m.group(1), ""
        else:
            m = re.match(r"^(?:static\s+)?(?:const|var|@export\s+var|@onready\s+var)\s+(\w+)", ln)
            if m:
                cur_func, cur_decl = "", m.group(1)
            elif re.match(r"^(class|class_name|signal|enum|extends)\b", ln):
                cur_decl = ""
        func_at.append(cur_func)
        decl_at.append(cur_decl)

    stack: list[list] = []   # [bracket, callee, argcount, start_pos, before_text]
    i, n = 0, len(src)
    pending_key: dict[int, str] = {}   # id(stack frame) -> last dict key seen in that frame
    last_str_end = -1
    last_str_val = ""
    while i < n:
        c = src[i]
        if c == "#":
            j = src.find("\n", i)
            i = n if j < 0 else j
            continue
        if c in "([{":
            before = src[line_starts[pos_line(i)]:i]
            callee = ""
            if c == "(":
                m = IDENT_TAIL.search(before)
                if m:
                    callee = re.sub(r"\s+", "", m.group(1))
                    if before[:m.start(1)].endswith("@"):
                        callee = "@" + callee   # an annotation: @rpc("authority", ...)
                    if callee in ("return", "if", "elif", "while", "and", "or", "not", "in", "else", "match",
                                  "for", "await", "var", "const", "is", "as"):
                        callee = ""
            stack.append([c, callee, 0, i, before])
            i += 1
            continue
        if c in ")]}":
            if stack:
                stack.pop()
            i += 1
            continue
        if c == "," and stack:
            stack[-1][2] += 1
            i += 1
            continue
        if c == ":" and stack and stack[-1][0] == "{" and last_str_end >= 0 \
                and src[last_str_end:i].strip() == "":
            pending_key[id(stack[-1])] = last_str_val
            i += 1
            continue
        if c in "\"'":
            prefix_ch = src[i - 1] if i > 0 else ""
            raw_prefix = prefix_ch in "rR" and (i < 2 or not (src[i - 2].isalnum() or src[i - 2] == "_"))
            triple = src[i:i + 3] == c * 3
            q = c * 3 if triple else c
            j = i + len(q)
            buf = []
            while j < n:
                if src[j] == "\\" and not raw_prefix:
                    buf.append(src[j:j + 2])
                    j += 2
                    continue
                if src.startswith(q, j):
                    break
                if not triple and src[j] == "\n":
                    break
                buf.append(src[j])
                j += 1
            raw = "".join(buf)
            end = j + len(q)
            li = pos_line(i)
            ls = line_starts[li]
            le = line_starts[li + 1] - 1 if li + 1 < len(line_starts) else n
            line_text = src[ls:le]
            prefix = src[ls:i - (1 if raw_prefix else 0)]
            suffix_end = src.find("\n", end)
            suffix = src[end:suffix_end if suffix_end >= 0 else n]
            top = stack[-1] if stack else None
            callee, argi, bracket, bb = "", 0, "", ""
            for fr in reversed(stack):
                if fr[0] == "(" and fr[1]:   # (grouping parentheses have no callee: look further out)
                    callee, argi = fr[1], fr[2]
                    break
            chain = [fr[1] for fr in stack if fr[0] == "(" and fr[1]]
            if top:
                bracket, bb = top[0], top[4]
                if top[0] != "(":
                    argi = top[2]
            dict_key = ""
            if top and top[0] == "{":
                dict_key = pending_key.pop(id(top), "")
            sigil = prefix_ch if prefix_ch in "&^" else ""
            if not sigil:
                lits.append(Lit(rel, li + 1, i - ls, raw, prefix, suffix, line_text, callee, argi,
                                bracket, bb, func_at[li], decl_at[li], dict_key, chain=chain))
            last_str_end, last_str_val = end, raw
            i = end
            continue
        i += 1
    return lits


# ---------------------------------------------------------------------------------------
# Is this literal player-facing?  Returns "" to keep it, or a reason to drop it.
# ---------------------------------------------------------------------------------------
def letters(s: str) -> str:
    s = ESCAPES.sub(" ", BBCODE.sub("", s))
    return re.sub(r"[^A-Za-zÀ-ɏ]", "", PLACEHOLDER.sub("", s))


def is_dict_key(l: Lit) -> bool:
    return l.bracket == "{" and re.match(r"^\s*:", l.suffix) is not None


def is_match_pattern(l: Lit) -> bool:
    """A `match` arm's pattern: `"a", "b": return "Shown"` (the patterns, not the value)."""
    if l.bracket:
        return False
    t = l.line_text
    st = t.lstrip()
    if not st.startswith('"'):
        return False
    i, depth = len(t) - len(st), 0
    while i < len(t):
        ch = t[i]
        if ch == '"':
            j = t.find('"', i + 1)
            while j > 0 and t[j - 1] == "\\":
                j = t.find('"', j + 1)
            if j < 0:
                return False
            i = j + 1
            continue
        if ch in "([{":
            depth += 1
        elif ch in ")]}":
            depth -= 1
        elif ch == ":" and depth == 0:
            return l.col < i
        elif ch == "#":
            return False
        i += 1
    return False


def is_compare(l: Lit) -> bool:
    p = l.prefix.rstrip()
    s = l.suffix.lstrip()
    if re.search(r"(==|!=|<=|>=|\bin|\bnot in|\bis)$", p):
        return True
    if re.match(r"^(==|!=|\bin\b)", s):
        return True
    if l.bracket == "[" and re.search(r"\b(in|not in)\s*$", l.bracket_before):
        return True
    return False


def strong_display(l: Lit) -> bool:
    """Contexts where even a lone lowercase word is shown."""
    p = l.prefix
    if re.search(r"\.(text|tooltip_text|placeholder_text|title|dialog_text)\s*\+?=", p):
        return True
    if re.search(r"\b\w*(text|label|title|sub|tip|hint|line|note|msg|caption|word|verb)\s*\+?:?=", p) and not l.callee:
        return True
    if classify_call(l.callee) and l.bracket == "(" and l.arg_index == 0:
        return True
    if re.search(r"\breturn\b", p) and DISPLAY_FUNC.search(l.func or "") and not l.callee \
            and not re.search(r"(mode_name|_key$|_id$|kind)", l.func or ""):
        return True
    if l.dict_key in ("name", "desc", "blurb", "label", "text", "title", "tip", "hint", "short", "verb",
                      "caption", "line", "msg", "say", "note", "sub", "help", "what", "unit"):
        return True
    return False


def drop_reason(l: Lit) -> str:
    raw = l.raw
    s = raw.strip()
    if not s:
        return "empty"
    if l.file in SKIP_FILES:
        return "skip file"
    if l.func and SKIP_FUNCS.match(l.func):
        return "skip func"
    if l.decl in SKIP_DECLS:
        return "skip decl"
    callee = l.callee
    short = callee.split(".")[-1] if callee else ""
    if callee and (SKIP_CALLS.match(callee) or SKIP_CALLS.match(short)) and not classify_call(callee):
        return "skip call %s" % callee
    if callee and FIRST_ARG_KEY_CALLS.match(short) and l.bracket == "(" \
            and (l.arg_index == 0 or short == "set_item_tooltip" and l.arg_index == 1):
        return "key arg"
    if re.search(r"\b(print|printerr|push_warning|push_error|Log\.\w+)\s*\(", l.prefix) \
            or any(LOG_CALLS.match(c) for c in l.chain):
        return "log line"
    if is_dict_key(l):
        return "dict key"
    if l.bracket == "[" and re.search(r"[\w)\]]\s*$", l.bracket_before) \
            and not re.search(r"\b(in|return|and|or|not|if|else|elif|for|match|var|const|await)\s*$", l.bracket_before):
        return "subscript key"
    if is_match_pattern(l):
        return "match pattern"
    if is_compare(l):
        return "compare"
    if RESOURCE.search(raw) and not re.search(r"\s", s):
        return "resource"
    if SHADERISH.search(raw):
        return "shader"
    if HEX.match(s) and not re.match(r"^[A-Za-z]+$", s):
        return "hex"
    if re.search(r"\.name\s*=\s*$", l.prefix):
        return "node name"
    if SKIP_ASSIGN.search(l.prefix) and " " not in s and not strong_display(l):
        return "id assign"
    lt = letters(raw)
    if len(lt) < 2:
        if not (len(lt) == 1 and strong_display(l) and len(s) > 1 and re.search(r"[A-Za-z]", s)):
            return "no words"
    if s in GODOT_TYPES and not (l.callee and l.bracket in ("(", "[") and classify_call(l.callee)):
        return "godot type"
    if s in ID_WORDS and not strong_display(l):
        return "id word"
    if IDISH.match(s):
        # a lone lowercase word (or "x2"-ish), possibly shown in a display context
        bare = PLACEHOLDER.sub("", s)
        if "_" in bare or "/" in bare or ":" in bare or "." in bare.strip("."):
            return "id"
        if not strong_display(l):
            return "lowercase id"
    # PascalCase compound ids like "TiltShift" or "DioramaCamera"
    if re.match(r"^[A-Z][a-z]+(?:[A-Z][a-z0-9]+)+\d*$", s) and not strong_display(l):
        return "pascal id"
    if re.match(r"^[A-Za-z]+\d+$", s) and not strong_display(l):
        return "id+num"
    if re.match(r"^[A-Za-z_]+[A-Za-z0-9_]*\.[A-Za-z_][\w.]*$", s):
        return "dotted id"
    return ""


# ---------------------------------------------------------------------------------------
# Context kind.
# ---------------------------------------------------------------------------------------
CALL_KINDS = [
    (r"(^|\.)(toast\.emit|_push_toast|push_toast|_toast|toast)$", "toast"),
    (r"(^|\.)(notice\.emit|tell|_tell|got_you|_note|note|say_note|_say_note|_say|say|say_ping|_tip|hand_note|_hand_note|_said)$", "hand note"),
    (r"(^|\.)(button|_button|_menu_button|_btn|_big_button|stamp_button|_stamp)$", "button"),
    (r"(^|\.)(heading|title_plate|_heading|_dialog_header|_section|_header|_title)$", "heading"),
    (r"(^|\.)(label|wrapped|caption|_label|_caption|_line|_text_label|chip|_chip|_row_label)$", "label"),
    (r"(^|\.)(add_item|add_check_item|add_radio_check_item|add_separator|set_item_text|_option_picker|_toggle_row|_check|_check_row|_choice_row|_slider_row)$", "option"),
    (r"(^|\.)(add_marker|marker)$", "map marker"),
    (r"(^|\.)(set_state|set_satellite)$", "badge"),
    (r"(^|\.)(show_message|_message|alert|_alert|_error|_fail|fail|_dialog|_confirm|confirm|popup)$", "dialog"),
    (r"(^|\.)(set_stage|_stage|stage)$", "loading stage"),
    (r"(^|\.)(window_set_title|set_title)$", "window title"),
    (r"(^|\.)(kick|_kick|disconnect_peer|drop_peer|reject|_reject|deny|_deny)$", "kick reason"),
    (r"(^|\.)(join_failed\.emit|disconnected\.emit|failed\.emit|refused\.emit)$", "dialog"),
    (r"(^|\.)(rpc_id|rpc)$", "message to a player"),
    (r"(^|\.)(set_item_tooltip)$", "tooltip"),
]


def classify_call(callee: str) -> str:
    if not callee:
        return ""
    for pat, kind in CALL_KINDS:
        if re.search(pat, callee):
            return kind
    return ""


def kind_of(l: Lit) -> str:
    p = l.prefix
    k = classify_call(l.callee)
    if k:
        return k
    if re.search(r"tooltip_text\s*\+?=", p):
        return "tooltip"
    if re.search(r"placeholder_text\s*=", p):
        return "placeholder"
    if re.search(r"dialog_text\s*=", p):
        return "dialog"
    if re.search(r"\.title\s*=|window_title", p):
        return "window title" if "window" in p.lower() else "title"
    if re.search(r"\.text\s*\+?=", p):
        return "label"
    if l.dict_key:
        k = {"name": "name", "desc": "description", "blurb": "blurb", "tip": "tip", "error": "error",
             "text": "text", "label": "label", "title": "title", "msg": "message"}.get(l.dict_key)
        if k:
            return k
        m = re.search(r"\b(\w+)\s*(?::\s*\w+\s*)?:?=\s*$", l.bracket_before)
        owner = m.group(1) if m else (l.decl or "")
        return "%s[%s]" % (owner, l.dict_key) if owner else "for %s" % l.dict_key
    if re.search(r"\breturn\b", p):
        return "returned text"
    if l.decl and not l.func:
        return ("list " if l.bracket in ("[", "{") else "const ") + l.decl
    found = re.findall(r"\b([A-Za-z_]\w*)\s*(?::\s*[\w\[\]]+\s*)?(?:\+=|:=|=)(?!=)", p)
    if found:
        return "text (%s)" % found[-1]
    if l.callee:
        return "text, %s()" % l.callee.split(".")[-1]
    return "text"


# ---------------------------------------------------------------------------------------
# Section routing.
# ---------------------------------------------------------------------------------------
MODE_FILES = re.compile(r"scripts/match/(capture|capture_view|moon_cheese|cheese_express|menagerie|menagerie_view|"
                        r"chalk_paths|chalk_view|automaton)\.gd$|scripts/actors/automaton\.gd$")

HUD_FUNCS = [
    (r"^(_fill_workshop|_shop\w*|shop_\w+|_fill_shop_list|_show_item|_fill_stash|_pick_stash\w*|_fill_classes|"
     r"_price_text|_buy_text|_buy|_card_name|_fill_inventory|_pack_\w+|pack_\w+|_add_star|_star\w*|"
     r"toggle_star|star_focused|_sync_stars|_style_star|recommended|_dialog_tabs|_menu_top|_clip_board|"
     r"_dialog_header|open_dialog|close_dialog|_maxed|_owned|_stash|deposit_materials|_fill_colors|_preview_color|"
     r"pick_color|_fill_blueprint|_on_tool_config|_change_class|_inset|first_sentence|tab_access|cycle_tab|_tab_kinds)$", S_SHOP),
    (r"^(_fill_pause|show_pause_page|cycle_pause_page|pause_respawn|_quit_pressed|export_map|_exit|"
     r"_sync_spectate)$", S_PAUSE),
    (r"^(_on_won|_show_results)$", S_RESULTS),
]
MENU_FUNCS = [
    (r"^(_show_setup|_show_host_setup|_setup_page|_section|_setting\w*|start_scrap|_size_text|_pick_team|"
     r"_pick_class|_goal_text|_option_picker|_focus_mode|_map_row|_on_map_picked|_selected_\w+|_seed|"
     r"_start_race|_show_free|_start_free)$", S_SETUP),
    (r"^(_show_credits|_credits_view)$", S_CREDITS),
    (r"^(_show_settings)$", S_SETTINGS),
    (r"^(_show_customize|_custom_\w+|_show_achievements|_pick_hat|_pick_stock|_animate_preview)$", S_CUSTOM),
    (r"^(_show_online|suggested_name|_host_free|_save_identity|split_address|_join|_refresh_servers|"
     r"_fetch_servers|_show_servers|_fetch_status|_process)$", S_ONLINE),
    (r"^(show_message)$", S_DIALOGS),
    (r"^(_start_tutorial)$", S_TUTORIAL),
]
FILE_SECTIONS = [
    (r"scripts/ui/main_menu\.gd$", S_MENU),
    (r"scripts/ui/(settings_panel|controller_diagram|help_view)\.gd$", S_SETTINGS),
    (r"scripts/core/(inputs|config|graphics)\.gd$", S_SETTINGS),
    (r"scripts/actors/(hats|paper_stocks)\.gd$", S_CUSTOM),
    (r"scripts/ui/loading_screen\.gd$", S_LOADING),
    (r"scripts/match/tutorial\.gd$", S_TUTORIAL),
    (r"scripts/ui/(jit_hints|goal_hint|stamina_bar|radial_badge|comms_wheel|perf_readout|frame_recorder)\.gd$", S_HUD),
    (r"scripts/match/(pings|ping_view)\.gd$", S_HUD),
    (r"scripts/match/(blueprint|sandbox)\.gd$", S_SHOP),
    (r"scripts/world/microvoxel_props\.gd$", S_SHOP),
    (r"scripts/match/match_view\.gd$", S_ARENAS),
    (r"scripts/core/sfx\.gd$", S_SETTINGS),
    (r"scripts/actors/(rat|rat_sprite|comms_input)\.gd$", S_HUD),
    (r"scripts/ui/delivery_sketch\.gd$", S_RESULTS),
    (r"scripts/world/blocks\.gd$", S_SHOP),
    (r"scripts/match/(mutators|extras|meteors|cat_attack|setup_phase)\.gd$", S_EXTRAS),
    (r"scripts/world/(arenas|arena_kit|map_generator|cavern_fields)\.gd$", S_ARENAS),
    (r"scripts/world/arenas/", S_ARENAS),
    (MODE_FILES.pattern, S_MODES),
    (r"scripts/(ui/admin_panel|net/admin|actors/spectator_cam)\.gd$", S_PAUSE),
    (r"scripts/(ui/results_screen|match/ribbons|core/career|ui/delivery_sketch)\.gd$", S_RESULTS),
    (r"scripts/net/", S_ONLINE),
    (r"scripts/ui/credits\.gd$", S_CREDITS),
    (r"scripts/ui/hud\.gd$", S_HUD),
    (r"scripts/actors/player_controller\.gd$", S_HAND),
]


REASON_KINDS = re.compile(r"^(returned text|error|dialog|text \((why|err|error|reason|msg)\))$")
PC_FUNCS = [
    (r"^(item_name|short_name|pack_sections|pack_entries|kind_of|role_of|destination)$", S_SHOP),
    (r"^(place_hint|zip_hint|trigger_verbs|_update_tool_visuals|_update_pantograph|_update_aim)$", S_HUD),
    (r"^(can_free_cam|spectate|follow|cycle_spectate|_spectate_\w+|_auto_spectate|_spec_\w+)$", S_PAUSE),
]


def section_of(l: Lit) -> str:
    f = l.file
    fn = l.func or ""
    if l.decl == "BOT_NAMES":
        return S_BOTS
    if f == "project.godot" or l.kind == "window title":
        return S_WINDOW
    if f.endswith("class_defs.gd"):
        if l.decl == "CLASSES" or "class" in fn.lower() or "abilit" in fn.lower():
            return S_CLASSES
        return S_SHOP
    if f.endswith("career.gd") and l.decl == "ACHIEVEMENTS":
        return S_CUSTOM
    if MODE_FILES.search(f):
        return S_MODES
    if l.kind == "toast":
        return S_TOAST
    if l.kind == "hand note":
        return S_HAND
    if l.kind in ("kick reason", "message to a player") or f in ("scripts/net/net.gd", "scripts/net/anti_cheat.gd"):
        return S_DIALOGS
    if l.kind == "dialog" and not f.startswith("scripts/match/"):
        return S_DIALOGS
    if f.endswith("hud.gd"):
        for pat, sec in HUD_FUNCS:
            if re.match(pat, fn):
                return sec
        return S_HUD
    if f.endswith("main_menu.gd"):
        if fn == "_header" or l.callee.endswith("_header"):
            return S_WINDOW
        if l.decl in ("HELP", "SETTINGS_TABS"):
            return S_SETTINGS
        if l.decl == "CUSTOM_TAB_NAMES":
            return S_CUSTOM
        for pat, sec in MENU_FUNCS:
            if re.match(pat, fn):
                return sec
        return S_MENU
    if f.endswith("player_controller.gd"):
        if l.decl:
            return S_SHOP
        for pat, sec in PC_FUNCS:
            if re.match(pat, fn):
                return sec
        return S_HAND
    if f.endswith("game_session.gd"):
        if fn == "_celebrate":
            return S_RESULTS
        if "stage" in l.kind:
            return S_LOADING
        return S_HUD
    if f.endswith("match/match.gd"):
        if l.decl == "STAT_NAMES":
            return S_RESULTS
        if l.decl or l.kind in ("map marker",) or "display_name" in l.kind:
            return S_HUD
        if REASON_KINDS.match(l.kind):
            return S_HAND
        return S_OTHER
    if (f.startswith("scripts/match/") and not f.endswith("_view.gd") and REASON_KINDS.match(l.kind)
            and not re.search(r"(sandbox|blueprint|tutorial|ribbons|setup_phase)\.gd$", f)):
        return S_HAND
    for pat, sec in FILE_SECTIONS:
        if re.search(pat, f):
            return sec
    return S_OTHER


# ---------------------------------------------------------------------------------------
# Non-.gd sources.
# ---------------------------------------------------------------------------------------
def scan_project() -> list[Lit]:
    out = []
    path = os.path.join(ROOT, "project.godot")
    with open(path, encoding="utf-8") as fh:
        for i, ln in enumerate(fh.read().split("\n"), 1):
            m = re.match(r'^(config/name|config/description|window/title|config/name_localized)\s*=\s*"(.*)"\s*$', ln)
            if m:
                kind = {"config/name": "app name / window title",
                        "config/description": "app description"}.get(m.group(1), m.group(1))
                out.append(Lit("project.godot", i, 0, m.group(2), "", "", ln, "", 0, "", "", "", "",
                               kind=kind, section=S_WINDOW))
    return out


def scan_tscn(rel: str, src: str) -> list[Lit]:
    out = []
    for i, ln in enumerate(src.split("\n"), 1):
        m = re.match(r'^(text|tooltip_text|placeholder_text|title|dialog_text)\s*=\s*"(.*)"\s*$', ln)
        if m and letters(m.group(2)):
            out.append(Lit(rel, i, 0, m.group(2), "", "", ln, "", 0, "", "", "", "",
                           kind="scene " + m.group(1), section=S_OTHER))
    return out


# ---------------------------------------------------------------------------------------
def display(raw: str) -> str:
    s = raw.replace("\r", "").replace("\n", "\\n")
    s = s.replace('\\"', '"').replace("\\'", "'")
    return s


def collect() -> tuple[list[Lit], list[Lit]]:
    kept, dropped = [], []
    for base, _dirs, files in os.walk(os.path.join(ROOT, "scripts")):
        for fn in sorted(files):
            if not fn.endswith(".gd"):
                continue
            path = os.path.join(base, fn)
            rel = os.path.relpath(path, ROOT).replace(os.sep, "/")
            with open(path, encoding="utf-8") as fh:
                src = fh.read()
            lits = scan_gd(rel, src)
            kept_here: dict[int, Lit] = {}
            for l in lits:
                why = drop_reason(l)
                if not why:
                    l.kind = kind_of(l)
                    if rel in ONLY_KINDS and l.kind not in ONLY_KINDS[rel]:
                        why = "not shown in this file"
                if why:
                    l.notes.append(why)
                    dropped.append(l)
                    continue
                kept_here.setdefault(l.line, l)
            # a lone lowercase word in a ternary with shown text: `"paused" if x else "woke up"`
            for l in lits:
                if l.notes and l.notes[0] == "lowercase id" and l.line in kept_here \
                        and (re.search(r"\belse\s*\(?\s*$", l.prefix) or re.match(r"^\s*\)?\s*if\b", l.suffix)):
                    l.notes.clear()
                    l.kind = kept_here[l.line].kind
                    dropped.remove(l)
            for l in lits:
                if l.notes:
                    continue
                l.section = section_of(l)
                if "\n" in l.raw:
                    kept.extend(split_lines(l))
                else:
                    kept.append(l)
    kept.extend(scan_project())
    for base, dirs, files in os.walk(ROOT):
        dirs[:] = [d for d in dirs if d not in (".godot", ".git", "build", "tests", "tools", "art")]
        for fn in sorted(files):
            if fn.endswith(".tscn"):
                path = os.path.join(base, fn)
                rel = os.path.relpath(path, ROOT).replace(os.sep, "/")
                with open(path, encoding="utf-8") as fh:
                    kept.extend(scan_tscn(rel, fh.read()))
    return kept, dropped


def split_lines(l: Lit) -> list[Lit]:
    """A triple-quoted text runs over several source lines: one entry per line, so each ID
    points at the line that holds that paragraph."""
    out = []
    for k, part in enumerate(l.raw.split("\n")):
        if not letters(part):
            continue
        out.append(Lit(l.file, l.line + k, 0, part, l.prefix, l.suffix, l.line_text, l.callee, l.arg_index,
                       l.bracket, l.bracket_before, l.func, l.decl, l.dict_key, l.kind + ", one line of a multi-line text"
                       if k == 0 else l.kind + ", continued from line %d" % l.line, l.section, list(l.notes)))
    return out


def link_compares(kept: list[Lit], dropped: list[Lit]) -> None:
    """Flag shown text that code also compares against (editing one side breaks the other)."""
    compared: dict[str, list[str]] = {}
    for d in dropped:
        if d.notes and d.notes[0] in ("compare", "dict key", "match pattern", "key arg") and " " in d.raw.strip():
            compared.setdefault(d.raw, []).append("%s:%d" % (d.file, d.line))
    for l in kept:
        refs = compared.get(l.raw)
        if refs:
            l.notes.append("also matched in code at " + ", ".join(refs[:3]) + (" ..." if len(refs) > 3 else ""))


def assembled(l: Lit) -> bool:
    """A piece of a sentence built with + or a format that joins other text."""
    if re.search(r"\+\s*$", l.prefix.rstrip()) or re.match(r"^\s*\+", l.suffix):
        return True
    if re.match(r'^\s*\.join\(', l.suffix):
        return True
    return False


ARROW = "\u2192"


def render(kept: list[Lit]) -> str:
    by_sec: dict[str, list[Lit]] = {s: [] for s in SECTIONS}
    seen = set()
    for l in sorted(kept, key=lambda x: (x.file, x.line, x.col)):
        key = (l.file, l.line, l.raw)
        if key in seen:
            continue
        seen.add(key)
        by_sec[l.section].append(l)
    out = []
    out.append("# Burrow Wars: every piece of player-facing text")
    out.append("")
    out.append("Every piece of text a player can see while running the game (window title, menus, Game Setup, "
               "settings and controls, HUD, sticky-note and hand messages, Workshop items, classes, Extras and "
               "Modifiers, arenas, modes, pause and admin screens, results, dialogs and errors, credits, bot "
               "names), pulled out of the code so the wording can be edited in one place and applied back.")
    out.append("")
    out.append("Generated by `python3 tools/extract_player_text.py` from branch `%s` on %s. "
               "The IDs in brackets are `file:line` at generation time: each entry is one string literal at "
               "that line of the code." % (BRANCH, DATE))
    out.append("")
    out.append("**How to edit:** change only the text after the arrow (%s); keep the ID; keep placeholders "
               "like `%%d`, `%%s`, `%%.1f` and `{jump}` exactly as they are (the game fills them in); delete "
               "nothing: mark a line CUT (write `CUT` right after the arrow) if you want it removed. `\\n` is a "
               "line break inside one text. Spaces at the start or end of a text are part of it (a piece that "
               "is glued to other text)." % ARROW)
    out.append("")
    out.append("Each line is `- [file:line] (context) %s text`. The context says what the text is: *button*, "
               "*label*, *heading*, *tooltip*, *placeholder* (grey hint in a text box), *option* (a settings or "
               "Game Setup choice), *toast* (the pinned sticky note, for everyone or a team), *hand note* (one "
               "player's note under the crosshair), *returned text* (a function's answer, shown by whatever "
               "called it), *NAME[key]* (the entry for `key` in the table NAME), *list NAME* (an entry in the "
               "list NAME), *text (var)* (put in a variable that is shown later), *name* / *description* / "
               "*blurb* (fields of an item, class or machine). Notes after a semicolon are for whoever applies "
               "the edits: *assembled with other text* (a piece of a longer line), *also matched in code at ...* "
               "(the code compares against this exact text there: change both or neither), *one line of a "
               "multi-line text*." % ARROW)
    out.append("")
    out.append("The same text appears once per place in the code that holds it, so a word used in two places "
               "is listed twice. Sections follow where the player sees the text; a few strings are used on "
               "more than one screen and sit under the first.")
    out.append("")
    counts = []
    for sec in SECTIONS:
        items = by_sec[sec]
        counts.append((sec, len(items)))
        out.append("## " + sec)
        out.append("")
        if not items:
            out.append("_No entries._")
            out.append("")
            continue
        last_file = None
        for l in items:
            if l.file != last_file:
                if last_file is not None:
                    out.append("")
                out.append("<!-- %s -->" % l.file)
                last_file = l.file
            notes = list(n for n in l.notes)
            if assembled(l):
                notes.insert(0, "assembled with other text")
            ctx = "; ".join([l.kind] + notes)
            out.append("- [%s:%d] (%s) %s %s" % (l.file, l.line, ctx, ARROW, display(l.raw)))
        out.append("")
    out.append("## Counts")
    out.append("")
    out.append("| Section | Entries |")
    out.append("|---|---:|")
    for sec, c in counts:
        out.append("| %s | %d |" % (sec, c))
    out.append("| **Total** | **%d** |" % sum(c for _, c in counts))
    out.append("")
    return "\n".join(out)


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--stdout", action="store_true", help="print the document instead of writing it")
    ap.add_argument("--dropped", action="store_true", help="list the dropped literals and why (tuning aid)")
    args = ap.parse_args()
    kept, dropped = collect()
    link_compares(kept, dropped)
    if args.dropped:
        for d in sorted(dropped, key=lambda x: (x.file, x.line)):
            print("%s:%d\t%s\t%s" % (d.file, d.line, d.notes[0], display(d.raw)))
        return 0
    doc = render(kept)
    if args.stdout:
        sys.stdout.write(doc)
    else:
        with open(OUT, "w", encoding="utf-8") as fh:
            fh.write(doc)
        print("wrote %s (%d lines)" % (os.path.relpath(OUT, ROOT), doc.count("\n")))
    return 0


if __name__ == "__main__":
    sys.exit(main())
