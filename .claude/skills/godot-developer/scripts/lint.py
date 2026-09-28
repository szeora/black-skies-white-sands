#!/usr/bin/env python3
"""Lints every GDScript file of a Godot 4 project headless, through the editor's own language
server, and prints the errors and warnings the editor would show (the project's own warning
settings apply). Prints nothing but the summary line when the project is clean; exits 1 when
anything was reported.

    python3 lint.py --godot /path/to/Godot [--project .] [--in-place] [--keep-going]

By default it lints a scratch copy of the project (rsynced into the system temp folder, `.git`
left out), so a headless editor never touches the `.godot/` cache of an editor the designer has
open. `--in-place` skips the copy. Needs rsync and nc on the PATH.
"""
import argparse, json, os, shutil, socket, subprocess, sys, tempfile, time

parser = argparse.ArgumentParser()
parser.add_argument('--godot', required=True, help='the engine binary')
parser.add_argument('--project', default='.', help='the project root (holds project.godot)')
parser.add_argument('--port', type=int, default=6021, help='a free port for the server')
parser.add_argument('--in-place', action='store_true', help='lint the project, not a copy')
parser.add_argument('--include-addons', action='store_true', help='also lint addons/')
args = parser.parse_args()

source = os.path.abspath(args.project)
if not os.path.isfile(os.path.join(source, 'project.godot')):
    sys.exit('no project.godot in %s' % source)
root = source
if not args.in_place:
    root = os.path.join(os.path.realpath(tempfile.gettempdir()), 'godot_lint',
                        os.path.basename(source))
    os.makedirs(root, exist_ok=True)
    subprocess.run(['rsync', '-a', '--delete', '--exclude', '.git', source + '/', root + '/'],
                   check=True)

editor = subprocess.Popen([args.godot, '--headless', '--editor', '--path', root, '--lsp-port',
                           str(args.port)], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
try:
    deadline = time.time() + 120
    sock = None
    while time.time() < deadline and sock is None:
        try:
            sock = socket.create_connection(('127.0.0.1', args.port), timeout=1)
        except OSError:
            time.sleep(0.5)
    if sock is None:
        sys.exit('the language server never came up on port %d' % args.port)
    sock.settimeout(0.25)
    pending = b''

    def send(message):
        body = json.dumps(message).encode('utf-8')
        sock.sendall(b'Content-Length: %d\r\n\r\n' % len(body) + body)

    def receive(wait):
        global pending
        found = []
        end = time.time() + wait
        while time.time() < end:
            try:
                chunk = sock.recv(1 << 16)
                if not chunk:
                    break
                pending += chunk
            except socket.timeout:
                pass
            while True:
                split = pending.find(b'\r\n\r\n')
                if split < 0:
                    break
                length = 0
                for line in pending[:split].split(b'\r\n'):
                    if line.lower().startswith(b'content-length:'):
                        length = int(line.split(b':')[1])
                if len(pending) < split + 4 + length:
                    break
                found.append(json.loads(pending[split + 4:split + 4 + length]))
                pending = pending[split + 4 + length:]
        return found

    send({'jsonrpc': '2.0', 'id': 1, 'method': 'initialize',
          'params': {'processId': os.getpid(), 'rootUri': 'file://' + root, 'capabilities': {}}})
    receive(2.0)
    send({'jsonrpc': '2.0', 'method': 'initialized', 'params': {}})
    paths = []
    for folder, dirs, files in os.walk(root):
        dirs[:] = [d for d in dirs if d != '.godot' and (args.include_addons or d != 'addons')
                   and not os.path.exists(os.path.join(folder, d, '.gdignore'))]
        paths += [os.path.join(folder, name) for name in sorted(files) if name.endswith('.gd')]
    reports = {}
    for path in paths:
        send({'jsonrpc': '2.0', 'method': 'textDocument/didOpen', 'params': {'textDocument': {
            'uri': 'file://' + path, 'languageId': 'gdscript', 'version': 1,
            'text': open(path, encoding='utf-8').read()}}})
        for message in receive(0.02):
            if message.get('method') == 'textDocument/publishDiagnostics':
                reports[message['params']['uri']] = message['params']['diagnostics']
    quiet_since = time.time()
    while len(reports) < len(paths) and time.time() - quiet_since < 10.0:
        batch = receive(0.5)
        if batch:
            quiet_since = time.time()
        for message in batch:
            if message.get('method') == 'textDocument/publishDiagnostics':
                reports[message['params']['uri']] = message['params']['diagnostics']
finally:
    editor.terminate()
    try:
        editor.wait(timeout=10)
    except subprocess.TimeoutExpired:
        editor.kill()

count = 0
for uri in sorted(reports):
    for one in reports[uri]:
        count += 1
        kind = {1: 'ERROR', 2: 'WARNING'}.get(one.get('severity'), 'NOTE')
        print('%s %s:%d %s' % (kind, os.path.relpath(uri[len('file://'):], root),
                               one['range']['start']['line'] + 1, one['message']))
missing = len(paths) - len(reports)
print('--- %d scripts, %d diagnostics%s' % (len(paths), count,
      ', %d never reported' % missing if missing else ''))
sys.exit(1 if count or missing else 0)
