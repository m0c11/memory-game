from pathlib import Path
import subprocess, os, sys, json, concurrent.futures, tempfile
BASE=Path(__file__).parent
ENGINE='/home/w0rn/Загрузки/Godot_v4.7.2-stable_mono_linux_x86_64/Godot_v4.7.2-stable_mono_linux.x86_64'
project=Path(sys.argv[1]);project=project if project.is_absolute() else BASE/project
out=BASE/sys.argv[2];out.mkdir(parents=True,exist_ok=True)
def run(name):
    dest=out/name.replace('_','-');dest.mkdir(parents=True,exist_ok=True)
    env=os.environ.copy()
    sandbox=Path(tempfile.mkdtemp(prefix=name+'-',dir='/home/w0rn/.hermes/cache/scratch'))
    for key in ['XDG_DATA_HOME','XDG_CONFIG_HOME','XDG_CACHE_HOME']:
        p=sandbox/key;p.mkdir(exist_ok=True);env[key]=str(p)
    args=[ENGINE,'--headless','--path',str(project),'--audio-driver','Dummy']
    if name=='import':args+=['--editor','--import']
    elif name=='startup':args+=['--quit-after','30']
    else:
        source=project/'tests'/(name+'.gd')
        script=sandbox/(name+'.gd');script.write_text(source.read_text().replace('"/tmp/','"user://'))
        args+=['--fixed-fps','60','--script',str(script)]
    try:
        result=subprocess.run(args,env=env,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True,timeout=180)
        text=result.stdout;code=result.returncode
    except subprocess.TimeoutExpired as exc:
        text=exc.stdout or b'';text=text.decode(errors='replace') if isinstance(text,bytes) else text;code=124
    (dest/'run.log').write_text(text)
    errors=[l for l in text.splitlines() if 'ERROR:' in l or l.startswith('FAIL')]
    summaries=[l for l in text.splitlines() if any(w in l for w in ['RESULT','checks,','checks;','failures'])]
    data={'name':name,'exit':code,'pass_lines':sum(l.startswith('PASS') for l in text.splitlines()),'errors':errors,'summaries':summaries,'log':str(dest/'run.log')}
    (dest/'result.json').write_text(json.dumps(data,ensure_ascii=False,indent=2));print(json.dumps(data,ensure_ascii=False),flush=True)
    return data
names=sys.argv[3:] or [p.stem for p in sorted((project/'tests').glob('*_smoke.gd'))]
with concurrent.futures.ThreadPoolExecutor(max_workers=2) as pool: results=list(pool.map(run,names))
(out/'results.json').write_text(json.dumps(results,ensure_ascii=False,indent=2))
sys.exit(1 if any(r['exit'] or r['errors'] for r in results) else 0)
