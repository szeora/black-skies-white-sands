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

It also reads the table for the house rule on case: whatever names something or commands
something (a heading, a setting, a button, an action, a thing) is in title case, every word
capitalised but the connectors, as a commit's title is; whatever says something (a note, a
status, a description) is a sentence. It prints the short lines that look like names and are
not in title case; one that is a sentence after all belongs in STATEMENTS. It reports and never
fails: read what it prints.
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
    'core/scene_manager.gd': ['FAILED'],
    'characters/attributes.gd': ['NAMES', 'TAGS'],
    'characters/vitals.gd': ['POOLS'],
    'characters/character.gd': ['DREAMER_COGNOMEN'],
    'characters/entity.gd': ['GROUPS'],
    'world/npc.gd': ['ROLE_NAMES'],
    'interface/pause/tabs/sheet.gd': ['EMPTY', 'ABILITY_HEADS'],
    'interface/widgets/character_profile.gd': ['FEEDS'],
    'interface/pause/tabs/inventory.gd': ['FILTER_NAMES', 'PLACE_NOTE'],
    'interface/pause/tabs/journal.gd': ['EMPTY', 'EMPTY_NOTE'],
    'interface/pause/tabs/grimoire.gd': ['SLOTS', 'NEW', 'BLANK', 'UNWRITTEN', 'FULL', 'COUNT'],
    'magic/spell.gd': ['NATURES'],
    'interface/saves/save_browser.gd': ['FIGHT_NOTE', 'ENDED_NOTE', 'MONTHS'],
    'interface/settings/access.gd': ['NOTES'],
    'interface/settings/keys.gd': ['LISTEN_NOTE', 'CALM_NOTE', 'CLASH_NOTE', 'SHARED_NOTE'],
    'interface/battle/glossary.gd': ['RULES', 'POOLS', 'ATTRIBUTES'],
    'interface/panels/service.gd': ['HEADS'],
}
DATA_FIELDS = ('display_name', 'blurb', 'lore', 'text', 'story', 'outfit', 'cognomen', 'title',
               'rules', 'line', 'first_line', 'later_line', 'loosed_line')
SCENE_FIELDS = ('text', 'tooltip_text', 'placeholder_text', 'title')
CONNECTORS = set('a an and as at by for from in into of on or over per the to under with after '
                 'than'.split())
STATEMENTS = {
    'Every enemy', 'One ally', 'Every ally', 'One enemy', 'One enemy wearing %s',
    'As what it repeats', 'Mount waiting, %d / %d', 'Nothing here yet',
    'Not enough Power — %d of %d', 'Not enough Essence — %d of %d', 'Nothing to aim it at',
    'Nothing in this pocket', 'Choose an item on the left', 'Nothing to do with it here',
    'An empty ring slot', 'No attributes', 'Not saved yet', 'The journey is over',
    'Last played %s', 'This save could not be read', 'The Dreamer wakes at the tower',
    'Press any button to start', 'Every point is spread', 'One enemy carrying %s',
    'One fallen ally', 'Shifted, skin %d',
}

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


def untitled(found):
    """The short lines that look like names and hold a word in lower case that is no connector."""
    odd = []
    for message in sorted(found):
        words = message.split()
        if not 2 <= len(words) <= 7 or not message[0].isupper() or message[-1] in '.?!…':
            continue
        if message in STATEMENTS:
            continue
        if any(word[0].islower() and word.lower() not in CONNECTORS for word in words[1:]):
            odd.append('    %-44s %s' % (message, sorted(set(found[message]))[0]))
    return odd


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
    odd = untitled(found)
    if odd:
        print('%d short lines are not in title case (a name or a command takes it; a line '
              'that says something goes in STATEMENTS):' % len(odd))
        print('\n'.join(odd))


main()
