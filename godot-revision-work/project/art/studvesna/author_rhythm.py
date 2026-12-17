#!/usr/bin/env python3
"""Offline authoring only. Run with system Python (numpy/scipy) and ffmpeg.
Produces saved UI nodes and a deterministic onset chart for dance.ogg, never
runs from Godot. No borrowed 114 BPM grid: timestamps follow this recording.
"""
import hashlib
import json
import subprocess
from pathlib import Path
import numpy as np
from scipy.signal import stft, find_peaks

ROOT = Path(__file__).resolve().parents[2]

def chart():
    source = ROOT / 'assets/studvesna/audio/dance.ogg'
    raw = subprocess.check_output(['ffmpeg', '-v', 'error', '-i', str(source), '-ac', '1', '-ar', '22050', '-f', 'f32le', '-'])
    samples = np.frombuffer(raw, dtype='<f4')
    _, times, spectrum = stft(samples, fs=22050, nperseg=1024, noverlap=768, boundary=None)
    magnitude = np.log1p(np.abs(spectrum)*100)
    flux = np.maximum(0, np.diff(magnitude, axis=1)).mean(axis=0)
    times = times[1:]
    peaks, _ = find_peaks(flux, distance=10, prominence=float(np.median(flux)*0.7))
    # Keep strong transients with breathing room. This leaves occasional quick
    # doubles but never keyboard chords or unplayable flurries.
    selected = []
    for i in sorted(peaks, key=lambda i: float(flux[i]), reverse=True):
        t = float(times[i])
        if t < 3.0 or t > len(samples)/22050-4.0: continue
        local = flux[np.abs(times-t)<3.0]
        if flux[i] < np.quantile(local, .78): continue
        if all(abs(t-float(times[j])) >= .29 for j in selected): selected.append(i)
    selected.sort(key=lambda i: times[i])
    pattern = [0,1,2,3,2,0,3,1,0,2,1,3,0,3,2,1]
    notes = [{'time':round(float(times[i]),4), 'lane':pattern[n%len(pattern)]} for n,i in enumerate(selected)]
    data = {'source':'res://assets/studvesna/audio/dance.ogg', 'source_sha256':hashlib.sha256(source.read_bytes()).hexdigest(),
            'method':'Positive log spectral-flux local peaks; 22050 Hz, 1024-sample Hann window, 256 hop; local 78th percentile, 0.29 s minimum spacing. Fixed authored lane phrases. No assumed constant BPM.',
            'duration':round(len(samples)/22050,6), 'notes':notes,
            'cues':[note['time'] for note in notes]}
    (ROOT/'resources/studvesna/rhythm.json').write_text(json.dumps(data, ensure_ascii=False, indent=2)+'\n')
    print('chart:',len(notes),'notes; duration:',data['duration'],'lanes:',sorted({n['lane'] for n in notes}))

def scene():
    out = ['[gd_scene format=3]\n']
    def style(name, color, border=None):
        out.append(f'[sub_resource type="StyleBoxFlat" id="{name}"]\nbg_color = Color({color})\ncorner_radius_top_left = 10\ncorner_radius_top_right = 10\ncorner_radius_bottom_left = 10\ncorner_radius_bottom_right = 10\n')
        if border: out.append(f'border_width_bottom = 3\nborder_color = Color({border})\n')
    style('back','0.025,0.028,0.055,1','0.55,0.39,0.23,1')
    style('note','1,1,1,1','0.12,0.12,0.2,1')
    style('result','0.055,0.065,0.12,1','1,0.76,0.37,1')
    style('energy','0.42,1,0.55,1')
    style('track','0.12,0.14,0.22,1')
    def node(name, kind, parent, box=None, extra=''):
        s=f'[node name="{name}" type="{kind}"'+(f' parent="{parent}"' if parent is not None else '')+']\n'
        if box:
            s+='layout_mode = 0\n'+''.join(f'offset_{side} = {v}.0\n' for side,v in zip(['left','top','right','bottom'],box))
        out.append(s+extra+'\n')
    def label(name,parent,text,box,size=20,extra=''):
        node(name,'Label',parent,box,f'text = {json.dumps(text, ensure_ascii=False)}\ntheme_override_font_sizes/font_size = {size}\nmouse_filter = 2\n'+extra)
    def button(name,parent,text,box):
        node(name,'Button',parent,box,f'text = "{text}"\nfocus_mode = 0\nmouse_default_cursor_shape = 2\n')
    node('Rhythm','Panel',None,[0,360,1280,720],'theme_override_styles/panel = SubResource("back")\nmouse_filter = 2\n')
    label('Title','.','ВМЕСТЕ В РИТМЕ',[32,12,330,48],24)
    label('Score','.','000000',[40,66,320,113],38)
    label('Combo','.','КОМБО  ×0',[40,116,330,150],24)
    label('Feedback','.','Приготовься…',[40,161,340,201],30)
    label('EnergyLabel','.','СИЛЫ',[40,221,320,247],17)
    node('Energy','ProgressBar','.',[40,255,320,271],'show_percentage = false\nvalue = 100.0\ntheme_override_styles/fill = SubResource("energy")\ntheme_override_styles/background = SubResource("track")\n')
    label('Misses','.','МИМО  0   ·   ЛУЧШЕЕ  0',[40,283,350,313],17)
    label('Hint','.','Нажимай у золотой линии\n← / A   ↓ / S   ↑ / W   → / D\n\nPerfect  ±75 мс\nGood  ±140 мс\nOK  ±240 мс',[930,82,1260,244],18,'autowrap_mode = 2\n')
    label('Mode','.','Танцуй. Держи ритм.',[930,250,1260,314],19,'autowrap_mode = 2\n')
    button('Watch','.','Просто смотреть',[960,14,1248,54])
    node('Timing','ProgressBar','.',[40,335,1240,341],'max_value = 1.0\nshow_percentage = false\n')
    node('Lanes','Control','.',[0,0,1280,360],'mouse_filter = 2\n')
    colors = ['0.349,0.851,1','0.42,1,0.549','1,0.549,0.851','1,0.722,0.302']
    for i,(glyph,key,col) in enumerate(zip('←↓↑→','ASWD',colors)):
        x = 380+i*128
        node('Lane%d'%i,'ColorRect','Lanes',[x,54,x+116,311],f'color = Color({col},0.09)\nmouse_filter = 2\n')
        node('Flash','ColorRect','Lanes/Lane%d'%i,[0,0,116,257],f'color = Color({col},0.0)\nmouse_filter = 2\n')
        label('Receptor','Lanes/Lane%d'%i,glyph,[0,202,116,250],34,f'horizontal_alignment = 1\ntheme_override_colors/font_color = Color({col},0.65)\n')
        label('Key%d'%i,'.',glyph+' / '+key,[x,310,x+116,336],19,'horizontal_alignment = 1\n')
    node('HitLine','ColorRect','.',[370,280,890,284],'color = Color(1,0.81,0.39,1)\nmouse_filter = 2\n')
    node('NotePool','Control','.',[0,48,1280,310],'mouse_filter = 2\nclip_contents = true\n')
    for i in range(24):
        node('Note%02d'%i,'Panel','NotePool',[388,0,488,44],'visible = false\nmouse_filter = 2\ntheme_override_styles/panel = SubResource("note")\n')
        label('Glyph','NotePool/Note%02d'%i,'←',[0,-3,100,45],36,'horizontal_alignment = 1\nvertical_alignment = 1\ntheme_override_colors/font_color = Color(0.025,0.035,0.06,1)\n')
    node('Result','Panel','.',[270,30,1010,320],'visible = false\nmouse_filter = 0\ntheme_override_styles/panel = SubResource("result")\n')
    label('Heading','Result','Танец получился!',[25,18,715,62],30,'horizontal_alignment = 1\n')
    label('Summary','Result','',[30,76,710,181],21,'horizontal_alignment = 1\n')
    button('Retry','Result','Ещё раз',[30,213,242,266])
    button('Continue','Result','К нашим · дальше',[264,213,710,266])
    button('Watch','Result','Смотреть без оценок',[264,213,710,266])
    (ROOT/'scenes/studvesna/rhythm.tscn').write_text('\n'.join(out))
    print('scene: 4 lanes, 24 authored note panels')

if __name__ == '__main__':
    chart()
    scene()
