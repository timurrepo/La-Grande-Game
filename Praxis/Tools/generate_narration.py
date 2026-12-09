#!/usr/bin/env python3
"""Optional developer-side ElevenLabs generation. No secrets are bundled in the app."""
import argparse
import getpass
import json
import os
from pathlib import Path
import re
import urllib.request

root = Path(__file__).resolve().parents[1] / 'Praxis' / 'LearningLibrary'
p = argparse.ArgumentParser(description=__doc__)
p.add_argument('--voice-en', required=True, help='ElevenLabs voice ID for English')
p.add_argument('--voice-ru', required=True, help='ElevenLabs voice ID for Russian')
p.add_argument('--lesson', type=int, help='Generate only this lesson (recommended for audition)')
p.add_argument('--dry-run', action='store_true')
p.add_argument('--force', action='store_true')
p.add_argument('--yes', action='store_true', help='Explicitly authorize billable requests')
a = p.parse_args()
voices = {'en': a.voice_en, 'ru': a.voice_ru}
if not all(re.fullmatch(r'[A-Za-z0-9_-]+', v) for v in voices.values()):
    p.error('Invalid voice ID')
lessons = json.loads((root / 'lessons.json').read_text(encoding='utf-8'))
jobs = [(item['id'], lang, item['text' + lang.upper()]) for item in lessons for lang in voices if a.lesson is None or a.lesson == item['id']]
jobs = [(i, lang, txt) for i, lang, txt in jobs if a.force or not (root / f'lesson-{i}-{lang}.mp3').exists()]
print(f'{len(jobs)} recordings, {sum(len(txt) for _, _, txt in jobs)} text characters. API credits may be charged.')
if a.dry_run or not jobs:
    raise SystemExit(0)
if not a.yes and input('Generate billable audio now? [y/N] ').strip().lower() != 'y':
    raise SystemExit('Cancelled')
key = os.environ.get('ELEVENLABS_API_KEY') or getpass.getpass('ElevenLabs API key (not saved): ')
if not key:
    raise SystemExit('API key required')
for i, lang, txt in jobs:
    url = f'https://api.elevenlabs.io/v1/text-to-speech/{voices[lang]}?output_format=mp3_44100_128'
    data = json.dumps({'text': txt, 'model_id': 'eleven_multilingual_v2', 'voice_settings': {'stability': 0.55, 'similarity_boost': 0.75}}, ensure_ascii=False).encode('utf-8')
    req = urllib.request.Request(url, data=data, headers={'xi-api-key': key, 'Content-Type': 'application/json', 'Accept': 'audio/mpeg'}, method='POST')
    with urllib.request.urlopen(req, timeout=120) as resp:
        audio = resp.read()
        if not resp.headers.get('Content-Type', '').startswith('audio/') or len(audio) < 1000:
            raise RuntimeError('Unexpected response; no file written')
    dest = root / f'lesson-{i}-{lang}.mp3'
    temp = dest.with_suffix('.tmp')
    temp.write_bytes(audio); temp.replace(dest)
    print(f'Saved {dest.name} ({len(audio)} bytes)')
