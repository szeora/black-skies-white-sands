#!/usr/bin/env bash
# Style audit for a Godot/GDScript project. Run from the project root:
#   bash ~/.claude/skills/godot-developer/scripts/audit.sh [path]
# Checks the mechanical house rules and prints nothing when the project is clean.

set -u
root="${1:-.}"
cd "$root" || exit 1
status=0

note() { printf '\n--- %s\n' "$1"; }

note "inferred assignment (:=)"
if grep -rn ":=" --include="*.gd" . | grep -v "/\.godot/" | grep -v "/legacy"; then status=1; fi

note "lines past column 99"
if find . -name "*.gd" -not -path "./.godot/*" -not -path "*/legacy*" \
	-exec awk 'length($0) > 99 {printf "%s:%d (%d cols)\n", FILENAME, FNR, length($0)}' {} \; \
	| grep .; then status=1; fi

note "banners that are not exactly 99 characters"
if find . -name "*.gd" -not -path "./.godot/*" -not -path "*/legacy*" \
	-exec awk '/^# [=-]+$/ && length($0) != 99 {printf "%s:%d (%d)\n", FILENAME, FNR, length($0)}' {} \; \
	| grep .; then status=1; fi

note "void functions not ending on pass, and names over five words"
python3 - <<'PY' || status=1
import os, re

bad = []
for root_dir, dirs, files in os.walk('.'):
    if '.godot' in root_dir or 'legacy' in root_dir:
        continue
    for name in files:
        if not name.endswith('.gd'):
            continue
        path = os.path.join(root_dir, name)
        lines = open(path, encoding='utf-8').read().split('\n')
        for index, line in enumerate(lines):
            head = re.match(r'^(\s*)(static )?func (\w+)\(.*\)\s*->\s*void:', line)
            if head:
                indent = len(head.group(1))
                last = None
                for below in lines[index + 1:]:
                    if below.strip() == '':
                        continue
                    if len(below) - len(below.lstrip('\t')) <= indent:
                        break
                    last = below.strip()
                if last != 'pass':
                    bad.append('NOPASS %s:%d %s' % (path, index + 1, head.group(3)))
            for found in re.findall(r'(?:func|var|const|signal)\s+(\w+)', line):
                words = [word for word in found.strip('_').split('_') if word]
                if len(words) > 5:
                    bad.append('LONGNAME %s:%d %s' % (path, index + 1, found))
print('\n'.join(bad) if bad else 'clean')
raise SystemExit(1 if bad else 0)
PY

note "functions with no brief comment line directly above them"
python3 - <<'PY3' || status=1
import io, os, re

FUNC = re.compile(r'^(?:static )?func ([A-Za-z_][A-Za-z0-9_]*)\s*\(')
BANNER = re.compile(r'^# [-=]{2,}')
bad = []
for root_dir, dirs, files in os.walk('.'):
    if '.godot' in root_dir or 'legacy' in root_dir:
        continue
    for name in sorted(files):
        if not name.endswith('.gd'):
            continue
        path = os.path.join(root_dir, name)
        lines = io.open(path, encoding='utf-8').read().split('\n')
        for index, line in enumerate(lines):
            found = FUNC.match(line)
            if not found:
                continue
            above = lines[index - 1] if index else ''
            if not above.startswith('#') or BANNER.match(above):
                bad.append('NOCOMMENT %s:%d %s' % (path, index + 1, found.group(1)))
print('\n'.join(bad) if bad else 'clean')
raise SystemExit(1 if bad else 0)
PY3

note "scene parent paths that name no declared node, and siblings that share a name"
python3 - <<'PY2' || status=1
import io, os, re

# A scene may place nodes under nodes it does not declare itself: those of the scene it inherits
# (its root is an instance) and those inside a scene it instances. Both are read, recursively, so
# a path into them counts as declared; only the scene's own nodes are checked for shared names,
# since a node an inheriting scene changes is written again under the same path.
NODE = re.compile(r'^\[node name="([^"]+)"(?:.*? parent="([^"]+)")?')
INSTANCE = re.compile(r'instance=ExtResource\("([^"]+)"\)')
EXT_PATH = re.compile(r'path="res://([^"]+)"')
EXT_ID = re.compile(r' id="([^"]+)"')

def scene_nodes(path, seen=()):
    """Every node path a scene declares, with those it inherits or instances, from its root."""
    if path in seen or not os.path.exists(path):
        return set()
    lines = io.open(path, encoding='utf-8').read().split('\n')
    scenes = {}
    for line in lines:
        if line.startswith('[ext_resource') and EXT_PATH.search(line) and EXT_ID.search(line):
            where = EXT_PATH.search(line).group(1)
            scenes[EXT_ID.search(line).group(1)] = os.path.join('.', where)
    found = set()
    for line in lines:
        node = NODE.match(line)
        if not node:
            continue
        leaf, parent = node.group(1), node.group(2)
        whole = None if parent is None else leaf if parent == '.' else '%s/%s' % (parent, leaf)
        if whole is not None:
            found.add(whole)
        inner = INSTANCE.search(line)
        if inner and inner.group(1) in scenes:
            for under in scene_nodes(scenes[inner.group(1)], seen + (path,)):
                found.add(under if whole is None else '%s/%s' % (whole, under))
    return found

bad = []
for root_dir, dirs, files in os.walk('.'):
    if '.godot' in root_dir or 'legacy' in root_dir:
        continue
    for name in sorted(files):
        if not name.endswith('.tscn'):
            continue
        path = os.path.join(root_dir, name)
        declared, rows = set(), []
        for index, line in enumerate(io.open(path, encoding='utf-8').read().split('\n'), 1):
            found = NODE.match(line)
            if not found:
                continue
            leaf, parent = found.group(1), found.group(2)
            whole = leaf if parent in (None, '.') else '%s/%s' % (parent, leaf)
            if whole in declared and parent is not None:
                bad.append('%s:%d a second node at "%s": two siblings share the name %s'
                        % (path, index, whole, leaf))
            declared.add(whole)
            rows.append((index, leaf, parent))
        reachable = declared | scene_nodes(path)
        for index, leaf, parent in rows:
            if parent not in (None, '.') and parent not in reachable:
                bad.append('%s:%d %s under "%s", which is never declared'
                        % (path, index, leaf, parent))
print('\n'.join(bad) if bad else 'clean')
raise SystemExit(1 if bad else 0)
PY2

note "scripts checked"
find . -name "*.gd" -not -path "./.godot/*" | wc -l

note "format strings split before the % operator (only the last piece is formatted)"
python3 - <<'PY' || status=1
import os, re

bad = []
slot = r'%[\d.]*[dsf]'
for root_dir, dirs, files in os.walk('.'):
    if '.godot' in root_dir or 'legacy' in root_dir:
        continue
    for name in files:
        if not name.endswith('.gd'):
            continue
        path = os.path.join(root_dir, name)
        lines = open(path, encoding='utf-8').read().split('\n')
        for index in range(len(lines) - 1):
            above = lines[index].rstrip()
            below = lines[index + 1].strip()
            if not above.endswith('"') or above.count('"') < 2:
                continue
            if not re.search(slot, above.split('"')[-2]):
                continue
            if re.match(r'\+ "(?:[^"\\]|\\.)*" % ', below):
                bad.append('%s:%d' % (path, index + 1))
print('\n'.join(bad) if bad else 'clean')
raise SystemExit(1 if bad else 0)
PY

note "stray probe autoloads"
if grep -n "probe" project.godot 2>/dev/null; then status=1; fi

exit $status
