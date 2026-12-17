#!/usr/bin/env python3
"""Offline authoring only. Run with system Python (numpy/scipy) and ffmpeg.
Rebuild the short chart from dance.ogg. The layout is edited in rhythm.tscn.
The shipped encore.ogg uses ffmpeg -t 74 -af afade=t=out:st=72.6:d=1.4:curve=hsin.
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
    cues = [round(float(times[i]), 4) for i in selected]

    # Fill longer gaps in later phrases with secondary attacks in the recording.
    frames = np.lib.stride_tricks.sliding_window_view(samples[:75*22050], 1024)[::256]
    energy = np.log1p(25*np.abs(np.fft.rfft(frames*np.hanning(1024))))
    attacks = np.maximum(np.diff(energy, axis=0), 0).mean(axis=1)
    indices, _ = find_peaks(attacks, distance=7)
    candidates = sorted(indices, key=lambda i: -attacks[i])
    notes, sections = [], []
    phrases = [
        (0, 23.7, 'Разминка', '0123210321030123', .52, None),
        (23.7, 48.3, 'Разгон', '0213203120130231', .28, 92),
        (48.3, 72.7, 'Финал', '03120321203130212301213023120321', .245, 79),
    ]
    for start, end, title, pattern, gap, percentile in phrases:
        sections.append({'time': start, 'title': title})
        phrase = []
        for t in cues:
            if start <= t < end and (not phrase or t-phrase[-1] >= gap):
                phrase.append(t)
        if percentile:
            threshold = np.percentile(attacks, percentile)
            for i in candidates:
                if attacks[i] < threshold:
                    break
                t = round(float(i+3)*256/22050, 4)
                if start < t < end and min(abs(t-k) for k in [start, end]+phrase) >= gap:
                    phrase.append(t)
        for i, t in enumerate(sorted(phrase)):
            notes.append({'time': t, 'lane': int(pattern[i % len(pattern)])})

    clip = source.with_name('encore.ogg')
    data = {
        'source': 'res://assets/studvesna/audio/encore.ogg',
        'source_sha256': hashlib.sha256(clip.read_bytes()).hexdigest(),
        'duration': 74,
        'method': 'Original recording, first 74 s. Spectral flux accents, sparse opening, alternating hands, final runs.',
        'sections': sections,
        'notes': notes,
        'cues': [note['time'] for note in notes],
    }
    (ROOT/'resources/studvesna/rhythm.json').write_text(json.dumps(data, ensure_ascii=False, indent=2)+'\n')
    print(len(notes), 'notes')

if __name__ == '__main__':
    chart()
