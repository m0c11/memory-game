from pathlib import Path
import os, subprocess, tempfile, sys
BASE = Path(__file__).parent
project = Path(sys.argv[1]) if len(sys.argv)>1 else BASE/'project'
out = BASE/(sys.argv[2] if len(sys.argv)>2 else 'reports/visual')
out.mkdir(parents=True,exist_ok=True)
sandbox = Path(tempfile.mkdtemp(prefix='visual-review-', dir='/home/w0rn/.hermes/cache/scratch'))
env = os.environ.copy()
for key in ['XDG_DATA_HOME','XDG_CONFIG_HOME','XDG_CACHE_HOME']:
    (sandbox/key).mkdir(); env[key]=str(sandbox/key)
env['GAME_CAPTURE_DIR']=str(out)
args=['/home/w0rn/Загрузки/Godot_v4.7.2-stable_mono_linux_x86_64/Godot_v4.7.2-stable_mono_linux.x86_64','--path',str(project),'--windowed','--resolution','1280x720','--audio-driver','Dummy','--display-driver','wayland','--disable-render-loop','--max-fps','60','--script',str(BASE/'project/tests/revision_visual_capture.gd')]
try:
    r=subprocess.run(args,env=env,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True,timeout=60)
    text=r.stdout; code=r.returncode
except subprocess.TimeoutExpired as e:
    text=e.stdout or b''; text=text.decode(errors='replace') if isinstance(text,bytes) else text;code=124
(out/'run.log').write_text(text)
print(text)
sys.exit(code or (1 if 'ERROR:' in text else 0))
