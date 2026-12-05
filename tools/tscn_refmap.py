#!/usr/bin/env python3
"""场景节点引用分析：给定 .tscn，列出每个节点被哪些脚本/场景引用，以及被哪些动画轨道驱动。

用法: python3 tscn_refmap.py <项目根> <场景相对路径> [输出文件]
"""
import os
import re
import sys
from collections import defaultdict

HEADER_RE = re.compile(r'^\[(\w+)(.*?)\]\s*$')
ATTR_RE = re.compile(r'(\w+)=("(?:[^"\\]|\\.)*"|\S+)')
NODEPATH_RE = re.compile(r'NodePath\("([^"]*)"\)')


def _balanced(value):
    """判断 tscn 里的多行值（{...} / [...]）是否已经收尾。"""
    stripped = re.sub(r'"(?:[^"\\]|\\.)*"', '', value)
    return stripped.count('{') + stripped.count('[') <= stripped.count('}') + stripped.count(']')


def parse_sections(path):
    """返回 [(kind, attrs, {key: value}), ...]，按文件顺序。"""
    out = []
    cur = None
    pending_key = None
    pending_val = ''
    with open(path, encoding='utf-8', errors='replace') as f:
        for line in f:
            line = line.rstrip('\n')
            m = HEADER_RE.match(line)
            if m:
                kind, rest = m.group(1), m.group(2)
                attrs = {k: v.strip('"') for k, v in ATTR_RE.findall(rest)}
                cur = [kind, attrs, {}]
                out.append(cur)
                pending_key = None
            elif cur is not None and not line.startswith(';'):
                if pending_key is not None:
                    pending_val += '\n' + line
                    if _balanced(pending_val):
                        cur[2][pending_key] = pending_val.strip()
                        pending_key = None
                    continue
                if '=' in line:
                    k, _, v = line.partition('=')
                    k = k.strip()
                    v = v.strip()
                    if _balanced(v):
                        cur[2][k] = v
                    else:
                        pending_key, pending_val = k, v
    return out


def scan_project(root, exts, skip_dirs=('.git', '.godot', 'reports', 'tools')):
    files = []
    for base, dirs, names in os.walk(root):
        dirs[:] = [d for d in dirs if d not in skip_dirs]
        for n in names:
            if n.endswith(exts):
                files.append(os.path.join(base, n))
    return files


def _resolve(base, target):
    """把相对节点路径解析成场景内的完整路径；越出根节点时返回 <soldier_parent>。"""
    parts = [] if base == '' else base.split('/')
    for seg in target.split('/'):
        if seg in ('', '.'):
            continue
        if seg == '..':
            if not parts:
                return '<soldier_parent>'
            parts.pop()
        else:
            parts.append(seg)
    return '/'.join(parts)


def main():
    root = sys.argv[1]
    scene_rel = sys.argv[2]
    out_path = sys.argv[3] if len(sys.argv) > 3 else None
    scene_abs = os.path.join(root, scene_rel)
    secs = parse_sections(scene_abs)

    nodes = []          # (full_path, name, type, parent, instance)
    subres = {}         # id -> (type, props)
    extres = {}         # id -> (type, path)
    conns = []
    for kind, attrs, props in secs:
        if kind == 'node':
            name = attrs.get('name', '')
            parent = attrs.get('parent')
            if parent is None:
                full = ''
            elif parent == '.':
                full = name
            else:
                full = parent + '/' + name
            nodes.append((full, name, attrs.get('type', ''), parent, attrs.get('instance', ''), props))
        elif kind == 'sub_resource':
            subres[attrs.get('id', '')] = (attrs.get('type', ''), props)
        elif kind == 'ext_resource':
            extres[attrs.get('id', '')] = (attrs.get('type', ''), attrs.get('path', ''))
        elif kind == 'connection':
            conns.append(attrs)

    # 动画轨道 -> 目标节点路径
    animated = defaultdict(set)      # node full path -> {animation name}
    anim_of_player = defaultdict(list)
    for full, name, typ, parent, inst, props in nodes:
        if typ != 'AnimationPlayer':
            continue
        lib_ids = re.findall(r'SubResource\("([^"]+)"\)', props.get('libraries', ''))
        player_parent = full.rsplit('/', 1)[0] if '/' in full else ''
        rn = NODEPATH_RE.findall(props.get('root_node', ''))
        root_path = _resolve(full, rn[0] if rn else '..')
        for lib_id in lib_ids:
            lib_type, lib_props = subres.get(lib_id, ('', {}))
            data = lib_props.get('_data', lib_props.get('data', ''))
            for aname, aid in re.findall(r'"([^"]*)":\s*SubResource\("([^"]+)"\)', data):
                atype, ap = subres.get(aid, ('', {}))
                if atype != 'Animation':
                    continue
                anim_of_player[full].append(aname)
                for k, v in ap.items():
                    if k.endswith('/path'):
                        for np in NODEPATH_RE.findall(v):
                            animated[_resolve(root_path, np.split(':')[0])].add('%s/%s' % (name, aname))

    # 全文引用扫描
    gd_files = scan_project(root, ('.gd',))
    tscn_files = [p for p in scan_project(root, ('.tscn',)) if os.path.abspath(p) != os.path.abspath(scene_abs)]
    gd_lines = {}
    for p in gd_files:
        with open(p, encoding='utf-8', errors='replace') as f:
            gd_lines[p] = f.read().split('\n')
    tscn_lines = {}
    for p in tscn_files:
        with open(p, encoding='utf-8', errors='replace') as f:
            tscn_lines[p] = f.read().split('\n')

    lines_out = []
    def w(s=''):
        lines_out.append(s)

    w('场景: %s' % scene_rel)
    w('节点数(文件内): %d  实例节点: %d' % (len(nodes), sum(1 for n in nodes if n[4])))
    w('')
    w('=== 节点引用表 ===')
    w('%-46s %-22s %s' % ('节点路径', '类型', '引用(gd: 路径/%名/名字; tscn) | 动画轨道 | 信号'))
    for full, name, typ, parent, inst, props in nodes:
        if full == '':
            continue
        esc = r'\s*/\s*'.join(re.escape(seg) for seg in full.split('/'))
        re_path = re.compile(r'(?<![A-Za-z0-9_/])' + esc + r'(?![A-Za-z0-9_])')
        re_pct = re.compile(r'%' + re.escape(name) + r'(?![A-Za-z0-9_])')
        re_name = re.compile(r'["\']' + re.escape(name) + r'["\']')
        gp = gpct = gn = 0
        samples = []
        for p, ls in gd_lines.items():
            for i, ln in enumerate(ls, 1):
                hit = None
                if re_path.search(ln):
                    hit = 'P'; gp += 1
                elif re_pct.search(ln):
                    hit = '%'; gpct += 1
                elif re_name.search(ln):
                    hit = 'N'; gn += 1
                if hit and len(samples) < 3:
                    rel = os.path.relpath(p, root)
                    samples.append('%s:%d [%s] %s' % (rel, i, hit, ln.strip()[:150]))
        tp = 0
        tsamples = []
        for p, ls in tscn_lines.items():
            for i, ln in enumerate(ls, 1):
                if re_path.search(ln):
                    tp += 1
                    if len(tsamples) < 2:
                        tsamples.append('%s:%d %s' % (os.path.relpath(p, root), i, ln.strip()[:130]))
        uniq = 'U' if props.get('unique_name_in_owner') == 'true' else ''
        sig = [c for c in conns if c.get('from') == full or c.get('to') == full]
        anim = animated.get(full, set())
        w('%-46s %-22s gd P=%d %%=%d N=%d tscn=%d %s anim=%d sig=%d' % (
            full, (typ or '实例:' + inst) + uniq, gp, gpct, gn, tp, '', len(anim), len(sig)))
        for s in samples:
            w('      gd  ' + s)
        for s in tsamples:
            w('      tscn ' + s)
        if anim:
            w('      动画: ' + ', '.join(sorted(anim)[:8]))
        for c in sig:
            w('      信号: %s -> %s.%s' % (c.get('signal', '?'), c.get('to', '?'), c.get('method', '?')))

    w('')
    w('=== 场景内信号连接（全量）===')
    for c in conns:
        w('  %s.%s -> %s.%s' % (c.get('from', '?'), c.get('signal', '?'), c.get('to', '?'), c.get('method', '?')))

    w('')
    w('=== 被动画轨道驱动的节点 ===')
    for target in sorted(animated):
        w('  %-40s %s' % (target, ', '.join(sorted(animated[target])[:6])))

    text = '\n'.join(lines_out)
    if out_path:
        with open(out_path, 'w', encoding='utf-8') as f:
            f.write(text + '\n')
    print('\n'.join(lines_out[:0]) or '')
    print('已写入 %s （%d 行）' % (out_path or '(未指定)', len(lines_out)))


if __name__ == '__main__':
    main()
