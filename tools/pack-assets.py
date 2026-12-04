#!/usr/bin/env python3
"""Packt assets/props/*/ (glTF + .bin + Texturen) und assets/hdri/workshop.hdr in
assets/packed-assets.js (base64). So laden die Requisiten auch dort, wo nur
.js/.jpg ausgeliefert werden (z. B. als Claude-Artefakt). Aufruf: python3 tools/pack-assets.py"""
import base64, glob, json, os, struct

def to_glb(gltf_path):
    d = os.path.dirname(gltf_path); j = json.load(open(gltf_path))
    blob = bytearray(open(os.path.join(d, j['buffers'][0]['uri']), 'rb').read())
    for im in j.get('images', []):
        while len(blob) % 4: blob.append(0)
        data = open(os.path.join(d, im.pop('uri')), 'rb').read()
        j['bufferViews'].append({'buffer': 0, 'byteOffset': len(blob), 'byteLength': len(data)})
        im['bufferView'] = len(j['bufferViews']) - 1; im['mimeType'] = 'image/jpeg'; blob += data
    while len(blob) % 4: blob.append(0)
    j['buffers'] = [{'byteLength': len(blob)}]
    js = json.dumps(j, separators=(',', ':')).encode()
    js += b' ' * ((4 - len(js) % 4) % 4)
    out = struct.pack('<III', 0x46546C67, 2, 12 + 8 + len(js) + 8 + len(blob))
    out += struct.pack('<II', len(js), 0x4E4F534A) + js + struct.pack('<II', len(blob), 0x004E4942) + bytes(blob)
    return out

pack = {'props': {}, 'hdri': None}
for g in sorted(glob.glob('assets/props/*/*.gltf')):
    pack['props'][os.path.basename(g)[:-5]] = base64.b64encode(to_glb(g)).decode()
pack['hdri'] = base64.b64encode(open('assets/hdri/workshop.hdr', 'rb').read()).decode()
with open('assets/packed-assets.js', 'w') as f:
    f.write('// automatisch erzeugt von tools/pack-assets.py – nicht von Hand bearbeiten\nwindow.TW_ASSETS = ' + json.dumps(pack) + ';\n')
print('assets/packed-assets.js', round(os.path.getsize('assets/packed-assets.js') / 1e6, 2), 'MB')
