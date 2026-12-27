#!/usr/bin/env python3
"""bun.lock -> package-lock.json (lockfileVersion 3), a port of scripts/build/npm-ci.ts of Bun 1.5.0
(packageLockFromBunLock). Usage: bunlock2npm.py <bun source dir>  (writes the lock to stdout)."""
import json, re, sys, os
root = sys.argv[1]
txt = open(os.path.join(root, 'bun.lock')).read()
lock = json.loads(re.sub(r',(\s*[}\]])', r'\1', txt))
man = json.load(open(os.path.join(root, 'package.json')))
REG = 'https://registry.npmjs.org'

def split_nv(spec):
    at = spec.rfind('@'); return spec[:at], spec[at + 1:]
def tarball(name, ver):
    base = name[name.index('/') + 1:] if name.startswith('@') else name
    return f'{REG}/{name}/-/{base}-{ver}.tgz'
def split_key(key):
    parts = []; rest = key
    while rest:
        if rest.startswith('@'):
            end = rest.find('/', rest.find('/') + 1)
        else:
            end = rest.find('/')
        if end == -1:
            parts.append(rest); break
        parts.append(rest[:end]); rest = rest[end + 1:]
    return parts
def nm_path(key): return '/'.join('node_modules/' + p for p in split_key(key))

pk = {}
rw = lock['workspaces']['']
root_entry = {'name': man['name'], 'version': man['version']}
if 'workspaces' in man: root_entry['workspaces'] = man['workspaces']
for f in ('dependencies', 'devDependencies', 'optionalDependencies', 'peerDependencies'):
    if rw.get(f): root_entry[f] = rw[f]
ws_names = {}
for path, ws in lock['workspaces'].items():
    if path == '': continue
    d = re.sub(r'^\./', '', path)
    ws_names[ws['name']] = d
    mf = json.load(open(os.path.join(root, d, 'package.json')))
    e = {}
    if ws['name'] != d[d.rfind('/') + 1:]: e['name'] = ws['name']
    if ws.get('version'): e['version'] = ws['version']
    if mf.get('license'): e['license'] = mf['license']
    for f in ('dependencies', 'devDependencies', 'optionalDependencies', 'peerDependencies'):
        if ws.get(f): e[f] = ws[f]
    pk[d] = e
    pk['node_modules/' + ws['name']] = {'resolved': d, 'link': True}

def reachable(roots, with_opt):
    seen = set()
    def walk(names):
        for n in names:
            if n in seen or n in ws_names: continue
            ent = lock['packages'].get(n)
            if ent is None or len(ent) == 1: continue
            seen.add(n)
            meta = ent[2]
            walk(list(meta.get('dependencies', {}).keys()))
            if with_opt: walk(list(meta.get('optionalDependencies', {}).keys()))
    walk(roots); return seen
wss = list(lock['workspaces'].values())
keys = lambda f: [k for w in wss for k in w.get(f, {}).keys()]
prod = reachable(keys('dependencies') + keys('optionalDependencies'), True)
nonopt = reachable(keys('dependencies') + keys('devDependencies'), False)
for key in sorted(lock['packages']):
    ent = lock['packages'][key]
    if len(ent) == 1: continue
    spec, _, meta, *integ = ent
    integrity = integ[0] if integ else None
    name, version = split_nv(spec)
    leaf = split_key(key)[-1]
    out = {'version': version, 'resolved': tarball(name, version)}
    if integrity: out['integrity'] = integrity
    if meta.get('cpu'): out['cpu'] = meta['cpu'] if isinstance(meta['cpu'], list) else [meta['cpu']]
    if key not in prod and leaf not in prod: out['dev'] = True
    if key not in nonopt and leaf not in nonopt: out['optional'] = True
    if meta.get('os'): out['os'] = meta['os'] if isinstance(meta['os'], list) else [meta['os']]
    if meta.get('dependencies'): out['dependencies'] = meta['dependencies']
    if meta.get('bin'):
        out['bin'] = {re.sub(r'^@[^/]+/', '', name): meta['bin']} if isinstance(meta['bin'], str) else meta['bin']
    if meta.get('optionalDependencies'): out['optionalDependencies'] = meta['optionalDependencies']
    if meta.get('peerDependencies'): out['peerDependencies'] = meta['peerDependencies']
    if meta.get('optionalPeers'): out['peerDependenciesMeta'] = {p: {'optional': True} for p in meta['optionalPeers']}
    pk[nm_path(key)] = out
packages = {'': root_entry}
for k in sorted(pk): packages[k] = pk[k]
print(json.dumps({'name': man['name'], 'version': man['version'], 'lockfileVersion': 3, 'requires': True, 'packages': packages}, indent=2))
