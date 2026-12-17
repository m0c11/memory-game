from pathlib import Path
import datetime, hashlib, json, os, shutil, sys

BASE = Path(__file__).resolve().parent
WORK = BASE / 'project'
MAIN = Path('/home/w0rn/Изображения/godot')
BASELINE = json.loads((BASE / 'source-manifest.json').read_text())

def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()

conflicts = [rel for rel, old in BASELINE.items()
             if not (MAIN / rel).is_file() or digest(MAIN / rel) != old]
assert not conflicts, f'Original project changed: {conflicts}'
assert all((WORK / rel).is_file() for rel in BASELINE), 'Unexpected removal in working copy'
plan = []
for source in sorted(WORK.rglob('*')):
    if not source.is_file() or '.godot' in source.parts:
        continue
    rel = str(source.relative_to(WORK))
    new = digest(source)
    old = BASELINE.get(rel)
    if new == old:
        continue
    assert old is not None or not (MAIN / rel).exists(), f'New file conflict: {rel}'
    plan.append({'path': rel, 'before_sha256': old, 'after_sha256': new})
assert plan, 'No files to deploy'
print(json.dumps({'files': len(plan), 'modified': sum(x['before_sha256'] is not None for x in plan),
                  'added': sum(x['before_sha256'] is None for x in plan)}, indent=2))
if '--apply' not in sys.argv:
    print('Dry run only; original project unchanged')
    sys.exit(0)

stamp = datetime.datetime.now().astimezone().strftime('%Y%m%d-%H%M%S')
backup = MAIN.parent / 'godot-backups' / ('gameplay-' + stamp)
backup.mkdir(parents=True, exist_ok=False)
record = {'main': str(MAIN), 'work': str(WORK), 'backup': str(backup), 'files': plan}
(backup / 'deployment.json').write_text(json.dumps(record, ensure_ascii=False, indent=2))
for item in plan:
    if item['before_sha256'] is not None:
        target = backup / 'files' / item['path']
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(MAIN / item['path'], target)
        assert digest(target) == item['before_sha256'], f'Backup mismatch: {target}'

written = []
try:
    for item in plan:
        target = MAIN / item['path']
        assert (digest(target) if target.exists() else None) == item['before_sha256'], f'Concurrent edit: {target}'
        target.parent.mkdir(parents=True, exist_ok=True)
        temp = target.with_name(target.name + '.revision-copy')
        shutil.copy2(WORK / item['path'], temp)
        assert digest(temp) == item['after_sha256'], f'Copy mismatch: {temp}'
        os.replace(temp, target)
        written.append(item)
    assert all(digest(MAIN / x['path']) == x['after_sha256'] for x in plan)
except Exception:
    for item in reversed(written):
        target = MAIN / item['path']
        if item['before_sha256'] is None:
            target.unlink()
        else:
            shutil.copy2(backup / 'files' / item['path'], target)
    raise
record['verified'] = True
(BASE / 'deployment-result.json').write_text(json.dumps(record, ensure_ascii=False, indent=2))
print('DEPLOYED_AND_HASH_VERIFIED', len(plan), 'files')
print('BACKUP', backup)
