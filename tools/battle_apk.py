"""Verify a Godot 4.3 plain-script APK or make an unsigned copy with updated gd/ scripts.

Only for a known matching export of this game. This cannot compare source scenes
with their compiled versions. Use Godot to export new resources or changed scenes.
"""
import argparse
from collections import Counter
from pathlib import Path
import re
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parents[1]
SIGNATURE = re.compile(r'META-INF/(?:MANIFEST\.MF|[^/]+\.(?:SF|RSA|DSA|EC))$', re.I)
START = b'res://tscn/game/GameRoot2.tscn'


def inspect(archive):
    files = set(archive.namelist())
    duplicates = [n for n, count in Counter(archive.namelist()).items() if count > 1]
    if duplicates or archive.testzip() is not None:
        raise ValueError('APK has duplicate names or damaged data')
    if START not in archive.read('assets/project.binary'):
        raise ValueError('Unexpected start scene')
    scripts = {}
    scenes = 0
    for folder in ('gd', 'tscn', 'addons'):
        for src in (ROOT / folder).rglob('*'):
            path = 'assets/' + src.relative_to(ROOT).as_posix()
            if src.suffix == '.gd':
                scripts[path] = src
            elif src.suffix == '.tscn':
                if path not in files:
                    target = re.search(r'path="res://([^"]+)"', archive.read(path + '.remap').decode())
                    if not target or 'assets/' + target[1] not in files:
                        raise ValueError('Missing remapped scene ' + path)
                scenes += 1
    actual = {name for name in files if name.startswith(('assets/gd/', 'assets/addons/', 'assets/tscn/'))
              and name.endswith('.gd')}
    if actual != set(scripts):
        raise ValueError('Different script list. Export with Godot. ' + str(sorted(actual ^ set(scripts))[:5]))
    changed = {p: f for p, f in scripts.items() if archive.read(p) != f.read_bytes()}
    print(f'{len(scripts)} scripts, {scenes} scene paths, {len(changed)} changed scripts')
    return changed


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('apk', type=Path)
    parser.add_argument('--unsigned', type=Path, help='Write a new unsigned APK for zipalign and apksigner')
    args = parser.parse_args()
    with ZipFile(args.apk) as src:
        changes = inspect(src)
        for name in sorted(changes):
            print(name)
        if not args.unsigned:
            if changes:
                raise SystemExit('Scripts differ from source')
            return
        if not changes or any(not name.startswith('assets/gd/') for name in changes):
            raise SystemExit('This option only supports updates to existing gd/ scripts')
        with ZipFile(args.unsigned, 'x') as out:
            for info in src.infolist():
                name = info.filename
                if not SIGNATURE.fullmatch(name):
                    out.writestr(info, changes[name].read_bytes() if name in changes else src.read(info))
    with ZipFile(args.unsigned) as out:
        if inspect(out):
            raise ValueError('Output verification failed')
    print('Unsigned file created. Align and sign before installation.')


if __name__ == '__main__':
    main()
