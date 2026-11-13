#!/usr/bin/env python3
"""Check a design document against the code it describes. Usage: tests/doccheck.py [doc ...]

A stale architecture document is worse than none, because it is trusted. This reads every
`code span` in the document and reports the ones the codebase no longer backs:

  paths     `core/game_state.gd`, `battle.tscn` — must exist (a bare filename matches any folder)
  classes   `BattleCamera` — must be a class_name, an autoload, or a known Godot type
  members   `GameState.save_data`, `Entity.rules()` — must exist on that class or a parent
  calls     `deploy(unit, row)` — must be a function or signal somewhere in the project

It over-reports rather than under-reports: node names, enum members and upstream asset filenames
all look like code. Read the output, do not gate on it.
"""
import io, os, re, sys

AUTOLOAD = {"GameState": "core/game_state.gd", "SaveManager": "core/save_manager.gd",
            "SceneManager": "core/scene_manager.gd", "AudioManager": "core/audio_manager.gd",
            "Settings": "core/settings.gd", "PauseMenu": "interface/pause/pause.gd"}

GODOT_TYPES = set("""Node Node2D Node3D Control Camera2D Camera3D CanvasLayer CanvasItem Resource
RefCounted Object Variant Array Dictionary String StringName Color Vector2 Vector2i Vector3 Rect2
Transform3D Basis Callable Signal Tween Timer SceneTree Viewport Window Label Label3D Button
BaseButton PanelContainer VBoxContainer HBoxContainer HFlowContainer GridContainer TextureRect
ProgressBar ColorRect MeshInstance3D OmniLight3D DirectionalLight3D Area3D StaticBody3D
CharacterBody3D CollisionShape3D BoxShape3D PlaneMesh QuadMesh CylinderMesh GPUParticles3D
ParticleProcessMaterial FogVolume FogMaterial StandardMaterial3D ShaderMaterial BaseMaterial3D
Shader Theme StyleBoxFlat Texture2D AudioStream AudioStreamPlayer AudioStreamPlayer3D PackedScene
RandomNumberGenerator InputEvent InputEventKey InputEventMouseButton InputEventMouseMotion InputMap
DisplayServer AudioServer ProjectSettings ResourceLoader FileAccess DirAccess JSON Engine Time OS
Marker3D SubViewport SubViewportContainer WorldEnvironment Environment GeometryInstance3D
CollisionObject3D PhysicsRayQueryParameters3D PhysicsShapeQueryParameters3D
PhysicsDirectSpaceState3D GradientTexture1D Gradient Font FontFile TextServer RID AABB
HeightMapShape3D WorldBoundaryShape3D Image ImageTexture MultiMesh ConcavePolygonShape3D
Compositor CompositorEffect RenderingDevice RDShaderFile SurfaceTool ArrayMesh Curve3D Curve2D
Path3D Texture2DRD Trail3D Line3D LineBase3D""".split())

GODOT_CALLS = set("""get_children add_child remove_child queue_free instantiate duplicate emit
connect print push_warning load preload lerp clamp min max abs round floor ceil sin cos atan2 randf
randi new free show hide set get call bind unproject_position is_position_behind grab_focus
change_scene_to_file create_tween tween_property tween_callback tween_interval append erase has
size is_empty front back pop_front push_back sort_custom find format join split strip_edges to_lower
capitalize begins_with substr has_point grow intersect_ray intersect_shape get_tree get_image
light reset_physics_interpolation get_camera_transform get_frustum
update_map_data_from_image""".split())

# Words the document uses as plain nouns that happen to be capitalised.
FICTION = set("""Sora Dreamer Nightmare Tower Omen Energy Power Essence Life Guard Dawn Twilight
Dusk Strength Dexterity Intellect Psyche Forward Blender Music Sound Ground Edge Reach Suit Beat
Team Row Highlight Kind Filter Slot Weight Span Brew Look Mood Voice Keep""".split())

EXTS = "gd|tscn|tres|md|json|sh|gdshader|gdshaderinc|glsl|exr|ttf|otf|png|ogg|mp3|wav"


# A file's path from the project root, written with forward slashes on every machine.
def local(base, name):
    return os.path.relpath(os.path.join(base, name), ".").replace(os.sep, "/").replace("./", "")


# Reads the whole project once: which classes exist, what each one declares, and what it extends.
def survey():
    classes, files, members, parent, nodes = set(), set(), {}, {}, set()
    for base, dirs, names in os.walk("."):
        if ".godot" in base or ".git" in base:
            continue
        for n in names:
            files.add(local(base, n))
            if n.endswith(".tscn"):
                scene = io.open(os.path.join(base, n), encoding="utf-8").read()
                nodes |= set(re.findall(r'^\[node name="([^"]+)"', scene, re.M))
            if n.endswith((".gdshader", ".gdshaderinc")):
                shader = io.open(os.path.join(base, n), encoding="utf-8").read()
                members["@" + n] = set(re.findall(
                        r"^(?:float|vec[234]|bool|int|void|mat[234]) (\w+)\(", shader, re.M))
                continue
            if not n.endswith(".gd"):
                continue
            path = local(base, n)
            src = io.open(os.path.join(base, n), encoding="utf-8").read()
            own = set(re.findall(r"^(?:static )?func (\w+)", src, re.M))
            own |= set(re.findall(r"^(?:@export\w*(?:\([^)\n]*\))?\s+\w*\s*|@onready |static )?(?:var|const) (\w+)",
                                 src, re.M))
            own |= set(re.findall(r"^signal (\w+)", src, re.M))
            own |= set(re.findall(r"^enum (\w+)", src, re.M))
            for block in re.findall(r"^enum \w* *\{([^}]*)\}", src, re.M):
                own |= {v.strip().split("=")[0].strip() for v in block.split(",") if v.strip()}
            extends = re.search(r"^extends (\w+)", src, re.M)
            named = re.search(r"^class_name (\w+)", src, re.M)
            members["@" + path] = own
            parent["@" + path] = extends.group(1) if extends else None
            if named:
                classes.add(named.group(1))
                members[named.group(1)] = own
                parent[named.group(1)] = extends.group(1) if extends else None
    return classes, files, members, parent, nodes


# Every function and signal name declared anywhere, for checking bare calls.
def every_call(members):
    found = set()
    for own in members.values():
        found |= own
    return found


# Whether a class or one of its parents declares a member.
def declares(members, parent, owner, name):
    seen = set()
    while owner and owner not in seen:
        seen.add(owner)
        if name in members.get(owner, ()):
            return True
        owner = parent.get(owner)
    return owner is None and False


# Reports every code span in one document that the codebase no longer backs.
def check(doc, classes, files, members, parent, calls, nodes):
    bases = {f.rsplit("/", 1)[-1] for f in files}
    folders = {d for f in files for d in [f.rsplit("/", 1)[0] + "/"] if "/" in f}
    bad = []
    for index, line in enumerate(io.open(doc, encoding="utf-8").read().split("\n"), 1):
        for raw in re.findall(r"`([^`\n]+)`", line):
            text = raw.strip()
            probe = text[6:] if text.startswith("res://") else text
            if re.fullmatch(r"[\w/.\-]+\.(%s)" % EXTS, probe):
                known = probe in files if "/" in probe else probe in bases
                if not known:
                    bad.append((index, text, "no such file"))
            elif re.fullmatch(r"[\w/\-]+/", probe):
                if probe not in folders:
                    bad.append((index, text, "no such folder"))
            elif re.fullmatch(r"([A-Z]\w+)\.(\w+)\(?\)?", text):
                owner, name = text.split(".")[0], re.split(r"[.(]", text)[1]
                key = "@" + AUTOLOAD[owner] if owner in AUTOLOAD else owner
                if key in members and not declares(members, parent, key, name):
                    bad.append((index, text, "%s has no %s" % (owner, name)))
            elif re.match(r"^(\w+)\(", text) and "." not in text.split("(")[0]:
                name = re.match(r"^(\w+)\(", text).group(1)
                if name not in calls and name not in GODOT_CALLS:
                    bad.append((index, text, "no such function"))
            elif re.fullmatch(r"[A-Z][a-z0-9]+([A-Z][A-Za-z0-9]*)*", text):
                if text not in classes and text not in AUTOLOAD and text not in GODOT_TYPES \
                        and text not in FICTION and text not in nodes:
                    bad.append((index, text, "no such class"))
    return bad


# Checks each document named on the command line, or the four design documents by default.
def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8")
    docs = sys.argv[1:] or ["documents/ARCHITECTURE.md", "documents/ROADMAP.md",
                            "documents/SOURCE.md", "documents/TERRAIN.md"]
    classes, files, members, parent, nodes = survey()
    calls = every_call(members)
    total = 0
    for doc in docs:
        bad = check(doc, classes, files, members, parent, calls, nodes)
        print("--- %s: %d to look at" % (doc, len(bad)))
        for index, text, why in bad:
            print("    %s:%d  `%s`  — %s" % (doc, index, text, why))
        total += len(bad)
    print("total %d" % total)
    return 0
main()
