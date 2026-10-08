#!/usr/bin/env python3
"""Writes the game's string table: every piece of text a player reads, as a gettext template
(locale/messages.pot) that a translator copies to a language's .po file (Poedit reads it).

    python3 tests/strings.py          # writes locale/messages.pot and prints a count

It gathers the text from three places:
  - scripts: the literals handed to tr(), tr_n() and TranslationServer.translate(), a string
    split over lines with + joined back, and the constants listed in DISPLAY_CONSTANTS below,
    which hold display text but are translated where they are shown;
  - scenes: the text, tooltip_text, placeholder_text and title properties;
  - data: the text fields of the resources (DATA_FIELDS), the names, blurbs and dialogue.
A new constant of display text belongs in DISPLAY_CONSTANTS; a new text field in DATA_FIELDS.
Godot's own template generator (Project Settings > Localization) reads scripts and scenes but not
constants or custom resources, which is why this exists.
"""
import os, re, sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
OUT = os.path.join(ROOT, 'locale', 'messages.pot')
SKIP = ('.godot', '.git', 'addons', 'tests', 'documents', '.claude', 'assets')

DISPLAY_CONSTANTS = {
    'core/save_data.gd': ['MODES', 'MODE_LINES', 'SCAR_NAME'],
    'core/settings.gd': ['NAMES', 'PAD_BUTTONS', 'PAD_AXES', 'VISIONS'],
    'core/save_entry.gd': ['NAMES'],
    'core/game_state.gd': ['TOWER_PLACE'],
    'world/overworld.gd': ['PLACES'],
    'world/tower/loft.gd': ['UPPER_PLACE'],
    'core/graphics.gd': ['TIERS', 'NAMES', 'CHOICES', 'NOTES'],
    'core/scene_manager.gd': ['LOADING', 'FAILED'],
    'characters/attributes.gd': ['NAMES', 'TAGS'],
    'characters/vitals.gd': ['POOLS'],
    'characters/character.gd': ['DREAMER_COGNOMEN'],
    'characters/entity.gd': ['GROUPS'],
    'world/npc.gd': ['ROLE_NAMES'],
    'interface/pause/tabs/sheet.gd': ['EMPTY', 'ABILITY_HEADS', 'FEEDS'],
    'interface/pause/tabs/inventory.gd': ['FILTER_NAMES', 'PLACE_NOTE'],
    'interface/pause/tabs/journal.gd': ['EMPTY', 'EMPTY_NOTE'],
    'interface/saves/save_browser.gd': ['FIGHT_NOTE', 'ENDED_NOTE', 'MONTHS'],
    'interface/settings/access.gd': ['NOTES'],
    'interface/settings/keys.gd': ['LISTEN_NOTE', 'CALM_NOTE', 'CLASH_NOTE', 'SHARED_NOTE'],
    'interface/battle/glossary.gd': ['RULES', 'POOLS', 'ATTRIBUTES'],
}
DATA_FIELDS = ('display_name', 'blurb', 'lore', 'text', 'story', 'outfit', 'cognomen', 'title',
               'rules')
SCENE_FIELDS = ('text', 'tooltip_text', 'placeholder_text', 'title')

LITERAL = r'"((?:[^"\\]|\\.)*)"'
BARE = r'"(?:[^"\\]|\\.)*"'
JOINED = r'%s(?:\s*\\?\s*\+\s*%s)*' % (BARE, BARE)
CALL = re.compile(r'\b(tr|TranslationServer\.translate)\(\s*(%s)' % JOINED, re.S)
PLURAL = re.compile(r'\btr_n\(\s*(%s)\s*,\s*(%s)' % (JOINED, JOINED), re.S)


def joined(text):
    return ''.join(m.group(1) for m in re.finditer(LITERAL, text))


def worded(text):
    return re.search(r'[A-Za-z]{2,}', text.replace('\\n', ' ')) is not None


def line_of(source, index):
    return source.count('\n', 0, index) + 1


def gather():
    found = {}
    plurals = {}

    def add(message, where):
        message = message.replace('\n', '\\n')
        if worded(message):
            found.setdefault(message, []).append(where)

    for folder, dirs, files in os.walk(ROOT):
        dirs[:] = [d for d in dirs if d not in SKIP]
        for name in sorted(files):
            path = os.path.join(folder, name)
            local = os.path.relpath(path, ROOT)
            if name.endswith('.gd'):
                source = open(path, encoding='utf-8').read()
                for m in CALL.finditer(source):
                    add(joined(m.group(2)), '%s:%d' % (local, line_of(source, m.start())))
                for m in PLURAL.finditer(source):
                    key = (joined(m.group(1)), joined(m.group(2)))
                    plurals.setdefault(key, []).append('%s:%d' % (local, line_of(source,
                                                                                 m.start())))
                for const in DISPLAY_CONSTANTS.get(local, []):
                    m = re.search(r'^const %s\b[^=]*(=.*?)(?=\n(?:const |var |@|#|\n))' % const,
                                  source, re.S | re.M)
                    if not m:
                        sys.exit('%s has no constant %s (DISPLAY_CONSTANTS)' % (local, const))
                    body = m.group(1)
                    at = line_of(source, m.start())
                    for piece in re.finditer(r'(?:(?<=[\[{,(=])|(?<=: ))\s*(%s)' % JOINED,
                                             body):
                        add(joined(piece.group(1)), '%s:%d' % (local, at))
            elif name.endswith('.tscn') or name.endswith('.tres'):
                source = open(path, encoding='utf-8').read()
                fields = SCENE_FIELDS if name.endswith('.tscn') else DATA_FIELDS
                kept = re.sub(r'\[node [^\]]*\]\n(?:(?!\[)[^\n]*\n)*?auto_translate_mode = 2\n'
                              r'(?:(?!\[)[^\n]*\n)*', lambda cut: '\n' * cut.group(0).count('\n'),
                              source)
                for m in re.finditer(r'^(%s) = %s' % ('|'.join(fields), LITERAL), kept, re.M):
                    add(m.group(2).replace('\n', '\\n'), '%s:%d' % (local, line_of(source,
                                                                                  m.start())))
    return found, plurals


def main():
    found, plurals = gather()
    out = ['# The string table of Black Skies White Sands, written by tests/strings.py.',
           '# Copy it to <language>.po (Poedit, or msginit) and add that file under Project',
           '# Settings > Localization > Translations.',
           'msgid ""', 'msgstr ""', '"Content-Type: text/plain; charset=UTF-8\\n"', '']
    for message in sorted(found):
        places = sorted(set(found[message]))
        out.append('#: ' + ' '.join(places[:6]))
        out.append('msgid "%s"' % message)
        out.append('msgstr ""')
        out.append('')
    for one, many in sorted(plurals):
        out.append('#: ' + ' '.join(sorted(set(plurals[(one, many)]))[:6]))
        out.append('msgid "%s"' % one)
        out.append('msgid_plural "%s"' % many)
        out.append('msgstr[0] ""')
        out.append('msgstr[1] ""')
        out.append('')
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    open(OUT, 'w', encoding='utf-8').write('\n'.join(out))
    print('%d messages and %d plurals written to %s' % (len(found), len(plurals),
                                                          os.path.relpath(OUT, ROOT)))


main()
