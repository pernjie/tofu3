"""Edo night-market look-dev: procedural geometry kit (pure Python + Blender bridge).

Python port of the locked WebGL studies' geometry builders
(tofu-stall-study/src/01_math_gl.js "Geo" + the stall Kit), so the Godot
assets match the HTML baselines vertex for vertex where it matters.

Authoring space is the studies' space: +Y up, front (customer side) toward +Z.
Only `to_blender()` / `build_object()` convert to Blender's Z-up; the glTF
exporter (export_yup=True) converts back, so Godot receives the study space.

Per-vertex channels written for the Godot shaders (assets/shaders/):
  COLOR_0  rgb = base colour (display space, like the study), a = emissive 0..1
  UV2      x = material code (MAT below), y = sumi ink (outline) weight
  UV       x = pip index (1..n, 0 = none) unless a part supplies real UVs
Normals are the analytic smooth normals of each builder, stored as custom
split normals so the inverted-hull outline never cracks or spikes.
"""

import math

# --------------------------------------------------------------------------
# Scalar / vector helpers (plain tuples, mirrors 01_math_gl.js)
# --------------------------------------------------------------------------


def clamp(x, a, b):
    return a if x < a else b if x > b else x


def lerp(a, b, t):
    return a + (b - a) * t


def smooth(e0, e1, x):
    t = clamp((x - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def hex_rgb(h):
    n = int(h.lstrip("#"), 16)
    return ((n >> 16) & 255) / 255.0, ((n >> 8) & 255) / 255.0, (n & 255) / 255.0


def v_add(a, b):
    return (a[0] + b[0], a[1] + b[1], a[2] + b[2])


def v_sub(a, b):
    return (a[0] - b[0], a[1] - b[1], a[2] - b[2])


def v_scale(a, s):
    return (a[0] * s, a[1] * s, a[2] * s)


def v_madd(a, b, s):
    return (a[0] + b[0] * s, a[1] + b[1] * s, a[2] + b[2] * s)


def v_dot(a, b):
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


def v_cross(a, b):
    return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


def v_len(a):
    return math.sqrt(a[0] * a[0] + a[1] * a[1] + a[2] * a[2])


def v_norm(a):
    ln = v_len(a)
    return (a[0] / ln, a[1] / ln, a[2] / ln) if ln > 1e-12 else (0.0, 1.0, 0.0)


def v_lerp(a, b, t):
    return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t)


# --------------------------------------------------------------------------
# 4x4 matrices (row-major nested tuples; same maths as the study's M4)
# --------------------------------------------------------------------------


def m_ident():
    return ((1.0, 0.0, 0.0, 0.0), (0.0, 1.0, 0.0, 0.0), (0.0, 0.0, 1.0, 0.0), (0.0, 0.0, 0.0, 1.0))


def m_mul(a, b):
    return tuple(tuple(sum(a[r][k] * b[k][c] for k in range(4)) for c in range(4)) for r in range(4))


def m_chain(*ms):
    out = ms[0]
    for m in ms[1:]:
        out = m_mul(out, m)
    return out


def m_translate(v):
    return ((1.0, 0.0, 0.0, v[0]), (0.0, 1.0, 0.0, v[1]), (0.0, 0.0, 1.0, v[2]), (0.0, 0.0, 0.0, 1.0))


def m_scale(s):
    return ((s, 0.0, 0.0, 0.0), (0.0, s, 0.0, 0.0), (0.0, 0.0, s, 0.0), (0.0, 0.0, 0.0, 1.0))


def m_rot_x(a):
    c, s = math.cos(a), math.sin(a)
    return ((1.0, 0.0, 0.0, 0.0), (0.0, c, -s, 0.0), (0.0, s, c, 0.0), (0.0, 0.0, 0.0, 1.0))


def m_rot_y(a):
    c, s = math.cos(a), math.sin(a)
    return ((c, 0.0, s, 0.0), (0.0, 1.0, 0.0, 0.0), (-s, 0.0, c, 0.0), (0.0, 0.0, 0.0, 1.0))


def m_rot_z(a):
    c, s = math.cos(a), math.sin(a)
    return ((c, -s, 0.0, 0.0), (s, c, 0.0, 0.0), (0.0, 0.0, 1.0, 0.0), (0.0, 0.0, 0.0, 1.0))


def m_trs(p, ry=0.0, rx=0.0, rz=0.0):
    return m_chain(m_translate(p), m_rot_y(ry), m_rot_x(rx), m_rot_z(rz))


def m_from_basis(x, y, z, p):
    return ((x[0], y[0], z[0], p[0]), (x[1], y[1], z[1], p[1]), (x[2], y[2], z[2], p[2]), (0.0, 0.0, 0.0, 1.0))


def m_point(m, p):
    return (
        m[0][0] * p[0] + m[0][1] * p[1] + m[0][2] * p[2] + m[0][3],
        m[1][0] * p[0] + m[1][1] * p[1] + m[1][2] * p[2] + m[1][3],
        m[2][0] * p[0] + m[2][1] * p[1] + m[2][2] * p[2] + m[2][3],
    )


def m_dir(m, d):
    return (
        m[0][0] * d[0] + m[0][1] * d[1] + m[0][2] * d[2],
        m[1][0] * d[0] + m[1][1] * d[1] + m[1][2] * d[2],
        m[2][0] * d[0] + m[2][1] * d[1] + m[2][2] * d[2],
    )


def m_invert_rigid(m):
    r = [[m[c][r] for c in range(3)] for r in range(3)]
    t = (m[0][3], m[1][3], m[2][3])
    o = [-(r[i][0] * t[0] + r[i][1] * t[1] + r[i][2] * t[2]) for i in range(3)]
    return (
        (r[0][0], r[0][1], r[0][2], o[0]),
        (r[1][0], r[1][1], r[1][2], o[1]),
        (r[2][0], r[2][1], r[2][2], o[2]),
        (0.0, 0.0, 0.0, 1.0),
    )


# --------------------------------------------------------------------------
# Geometry container + orientation helpers
# --------------------------------------------------------------------------


class Geom:
    """Indexed triangle soup: pos / nrm lists of 3-tuples, flat idx list, optional uv list."""

    def __init__(self, pos=None, nrm=None, idx=None, uv=None):
        self.pos = pos if pos is not None else []
        self.nrm = nrm if nrm is not None else []
        self.idx = idx if idx is not None else []
        self.uv = uv


def orient_all(pos, idx, nrm):
    """Per-triangle winding fix against the vertex normals (robust for open/closed meshes)."""
    for t in range(0, len(idx), 3):
        a, b, c = idx[t], idx[t + 1], idx[t + 2]
        n = v_cross(v_sub(pos[b], pos[a]), v_sub(pos[c], pos[a]))
        o = v_add(v_add(nrm[a], nrm[b]), nrm[c])
        if v_dot(n, o) < 0.0:
            idx[t + 1], idx[t + 2] = idx[t + 2], idx[t + 1]
    return idx


def fix_winding(pos, idx, outward):
    """Flip every triangle if the majority faces against the reference outward vectors."""
    score = 0
    for t in range(0, len(idx), 3):
        a, b, c = idx[t], idx[t + 1], idx[t + 2]
        n = v_cross(v_sub(pos[b], pos[a]), v_sub(pos[c], pos[a]))
        o = v_add(v_add(outward[a], outward[b]), outward[c])
        d = v_dot(n, o)
        score += 1 if d > 0 else (-1 if d < 0 else 0)
    if score < 0:
        for t in range(0, len(idx), 3):
            idx[t + 1], idx[t + 2] = idx[t + 2], idx[t + 1]
    return idx


def accumulate_normals(pos, idx):
    acc = [[0.0, 0.0, 0.0] for _ in pos]
    for t in range(0, len(idx), 3):
        a, b, c = idx[t], idx[t + 1], idx[t + 2]
        n = v_cross(v_sub(pos[b], pos[a]), v_sub(pos[c], pos[a]))
        for k in (a, b, c):
            acc[k][0] += n[0]
            acc[k][1] += n[1]
            acc[k][2] += n[2]
    out = []
    for n in acc:
        ln = math.sqrt(n[0] * n[0] + n[1] * n[1] + n[2] * n[2]) or 1.0
        out.append((n[0] / ln, n[1] / ln, n[2] / ln))
    return out


# --------------------------------------------------------------------------
# Builders (ports of Geo.* in the study)
# --------------------------------------------------------------------------


def rounded_box(hx, hy, hz, r=0.03, seg=2, taper=None):
    """Bevelled box with a true rounded edge radius; continuous normals (inverted-hull safe)."""
    r = max(1e-4, min(r, hx * 0.98, hy * 0.98, hz * 0.98))
    hh = (hx, hy, hz)
    ii = (hx - r, hy - r, hz - r)

    def coords(a):
        out = [-ii[a] - r * math.tan((k / seg) * math.pi / 4) for k in range(seg, 0, -1)]
        out.append(-ii[a])
        if ii[a] > 1e-6:
            out.append(ii[a])
        out += [ii[a] + r * math.tan((k / seg) * math.pi / 4) for k in range(1, seg + 1)]
        return out

    pos, nrm, idx = [], [], []
    for a in range(3):
        for s in (-1.0, 1.0):
            b, c = (a + 1) % 3, (a + 2) % 3
            lb, lc = coords(b), coords(c)
            nc = len(lc)
            base = len(pos)
            for i in range(len(lb)):
                for j in range(nc):
                    p = [0.0, 0.0, 0.0]
                    p[a] = s * hh[a]
                    p[b] = lb[i]
                    p[c] = lc[j]
                    inner = tuple(clamp(p[k], -ii[k], ii[k]) for k in range(3))
                    n = v_norm(v_sub(p, inner))
                    q = list(v_madd(inner, n, r))
                    if taper:
                        t = (q[1] + hy) / (2 * hy)
                        q[0] *= lerp(1, taper[0], t)
                        q[2] *= lerp(1, taper[1], t)
                    pos.append(tuple(q))
                    nrm.append(n)
            for i in range(len(lb) - 1):
                for j in range(nc - 1):
                    q = base + i * nc + j
                    idx += [q, q + nc, q + 1, q + 1, q + nc, q + nc + 1]
    orient_all(pos, idx, nrm)
    return Geom(pos, nrm, idx)


def lathe_smooth(profile, segs=32):
    """Lathe with smooth analytic normals. Profile [(r, y), ...] from the bottom axis up."""
    n = len(profile)
    cols = segs + 1
    pos, nrm = [], []
    for i in range(n):
        pa, pb = profile[max(i - 1, 0)], profile[min(i + 1, n - 1)]
        tr, ty = pb[0] - pa[0], pb[1] - pa[1]
        tl = math.hypot(tr, ty) or 1.0
        tr, ty = tr / tl, ty / tl
        nr, ny = ty, -tr
        r, y = profile[i]
        for j in range(segs + 1):
            a = (j / segs) * math.pi * 2
            ca, sa = math.cos(a), math.sin(a)
            pos.append((r * ca, y, r * sa))
            nrm.append((nr * ca, ny, nr * sa))
    idx = []
    for i in range(n - 1):
        for j in range(segs):
            a = i * cols + j
            b, c = a + 1, a + cols
            d = c + 1
            idx += [a, c, b, b, c, d]
    orient_all(pos, idx, nrm)
    return Geom(pos, nrm, idx)


def superellipsoid(a, b, c, e1, e2, seg_u=12, seg_v=8):
    def sp(x, e):
        return math.copysign(abs(x) ** e, x)

    cols = seg_u + 1
    pos, nrm = [], []
    for i in range(seg_v + 1):
        v = -math.pi / 2 + (i / seg_v) * math.pi
        cv, sv = math.cos(v), math.sin(v)
        for j in range(seg_u + 1):
            u = -math.pi + (j / seg_u) * math.pi * 2
            cu, su = math.cos(u), math.sin(u)
            pos.append((a * sp(cv, e1) * sp(cu, e2), b * sp(sv, e1), c * sp(cv, e1) * sp(su, e2)))
            n = (sp(cv, 2 - e1) * sp(cu, 2 - e2) / a, sp(sv, 2 - e1) / b, sp(cv, 2 - e1) * sp(su, 2 - e2) / c)
            if i == 0:
                n = (0.0, -1.0, 0.0)
            if i == seg_v:
                n = (0.0, 1.0, 0.0)
            nrm.append(v_norm(n))
    idx = []
    for i in range(seg_v):
        for j in range(seg_u):
            p0 = i * cols + j
            p1, p2 = p0 + 1, p0 + cols
            p3 = p2 + 1
            idx += [p0, p2, p1, p1, p2, p3]
    fix_winding(pos, idx, nrm)
    return Geom(pos, nrm, idx)


def tube(pts, rx=0.05, ry=None, segs=12, e=1.0, closed=False, up=(0.0, 1.0, 0.0), radius_fn=None, caps=True):
    """Swept superellipse tube along a polyline with analytic normals (Geo.tube)."""
    ry = rx if ry is None else ry
    rf = radius_fn or (lambda t: 1.0)
    n = len(pts)
    cols = segs + 1
    pos, nrm, idx = [], [], []
    prev_x = None
    frames = []
    for i in range(n):
        if closed:
            a, b = pts[(i - 1 + n) % n], pts[(i + 1) % n]
        else:
            a, b = pts[max(i - 1, 0)], pts[min(i + 1, n - 1)]
        tt = v_norm(v_sub(b, a))
        x = v_cross(up, tt)
        if v_len(x) < 1e-4:
            x = prev_x if prev_x else v_cross((1.0, 0.0, 0.0), tt)
        x = v_norm(x)
        if prev_x and v_dot(x, prev_x) < 0:
            x = v_scale(x, -1)
        prev_x = x
        y = v_norm(v_cross(tt, x))
        frames.append((tt, x, y))
        sc = rf(i / (n - 1) if n > 1 else 0.0)
        for j in range(segs + 1):
            th = (j / segs) * math.pi * 2
            c, s = math.cos(th), math.sin(th)
            px = math.copysign(abs(c) ** e, c) * rx * sc
            py = math.copysign(abs(s) ** e, s) * ry * sc
            nx = math.copysign(abs(c) ** (2 - e), c) / rx
            ny = math.copysign(abs(s) ** (2 - e), s) / ry
            nl = math.hypot(nx, ny) or 1.0
            nx, ny = nx / nl, ny / nl
            pos.append(v_add(pts[i], v_add(v_scale(x, px), v_scale(y, py))))
            nrm.append(v_add(v_scale(x, nx), v_scale(y, ny)))
    rows = n if closed else n - 1
    for i in range(rows):
        i1 = (i + 1) % n
        for j in range(segs):
            a = i * cols + j
            b = a + 1
            c = i1 * cols + j
            d = c + 1
            idx += [a, c, b, b, c, d]
    if not closed and caps:
        for end in (0, n - 1):
            tt = frames[end][0]
            nn = v_scale(tt, -1.0 if end == 0 else 1.0)
            ci = len(pos)
            pos.append(tuple(pts[end]))
            nrm.append(nn)
            r0 = len(pos)
            for j in range(segs + 1):
                pos.append(pos[end * cols + j])
                nrm.append(nn)
            for j in range(segs):
                idx += [ci, r0 + j, r0 + j + 1]
    orient_all(pos, idx, nrm)
    return Geom(pos, nrm, idx)


def surface(fn, nu, nv, hint=None, thick=0.0):
    """Parametric sheet fn(u, v) with accumulated normals; `thick` makes a closed thin shell."""
    cols = nu + 1
    pos = [fn(i / nu, j / nv) for j in range(nv + 1) for i in range(nu + 1)]
    nvtx = len(pos)
    idx = []
    for j in range(nv):
        for i in range(nu):
            a = j * cols + i
            b, c = a + 1, a + cols
            d = c + 1
            idx += [a, b, c, b, d, c]
    nrm = accumulate_normals(pos, idx)
    if hint:
        s = sum(v_dot(n, hint) for n in nrm)
        if s < 0:
            for t in range(0, len(idx), 3):
                idx[t + 1], idx[t + 2] = idx[t + 2], idx[t + 1]
            nrm = [v_scale(n, -1) for n in nrm]
    if not thick:
        return Geom(pos, nrm, idx)
    pos2 = list(pos) + [v_madd(pos[v], nrm[v], -thick) for v in range(nvtx)]
    nrm2 = list(nrm) + [v_scale(nrm[v], -1) for v in range(nvtx)]
    out = list(idx)
    for t in range(0, len(idx), 3):
        out += [idx[t] + nvtx, idx[t + 2] + nvtx, idx[t + 1] + nvtx]
    ring = list(range(nu + 1))
    ring += [j * cols + nu for j in range(1, nv + 1)]
    ring += [nv * cols + i for i in range(nu - 1, -1, -1)]
    ring += [j * cols for j in range(nv - 1, 0, -1)]
    cen = v_scale(tuple(sum(p[k] for p in pos) for k in range(3)), 1.0 / nvtx)
    base = len(pos2)
    for v in ring:
        p, n = pos[v], nrm[v]
        o = v_sub(p, cen)
        o = v_norm(v_sub(o, v_scale(n, v_dot(o, n))))
        pos2 += [p, v_madd(p, n, -thick)]
        nrm2 += [o, o]
    for k in range(len(ring)):
        a = base + k * 2
        b = base + ((k + 1) % len(ring)) * 2
        out += [a, b, a + 1, b, b + 1, a + 1]
    orient_all(pos2, out, nrm2)
    return Geom(pos2, nrm2, out)


def band_extrude(top, bot, x0, x1, n, depth):
    """Flat board between curves top(x) >= bot(x) on [x0, x1], extruded +-depth/2 in z."""
    pos, nrm, idx = [], [], []
    hz = depth / 2
    xs = [lerp(x0, x1, i / n) for i in range(n + 1)]
    for s in (1.0, -1.0):
        b = len(pos)
        for x in xs:
            pos += [(x, top(x), s * hz), (x, bot(x), s * hz)]
            nrm += [(0.0, 0.0, s), (0.0, 0.0, s)]
        for i in range(n):
            a = b + i * 2
            idx += [a, a + 1, a + 2, a + 2, a + 1, a + 3]
    for f, sy in ((top, 1.0), (bot, -1.0)):
        b = len(pos)
        for i in range(n + 1):
            x = xs[i]
            e = (x1 - x0) / n * 0.5
            dy = (f(min(x + e, x1)) - f(max(x - e, x0))) / (2 * e)
            nn = v_norm((-dy * sy, sy, 0.0))
            pos += [(x, f(x), hz), (x, f(x), -hz)]
            nrm += [nn, nn]
        for i in range(n):
            a = b + i * 2
            idx += [a, a + 1, a + 2, a + 2, a + 1, a + 3]
    for x, sx in ((x0, -1.0), (x1, 1.0)):
        b = len(pos)
        pos += [(x, top(x), hz), (x, top(x), -hz), (x, bot(x), hz), (x, bot(x), -hz)]
        nrm += [(sx, 0.0, 0.0)] * 4
        idx += [b, b + 1, b + 2, b + 2, b + 1, b + 3]
    orient_all(pos, idx, nrm)
    return Geom(pos, nrm, idx)


def boundary_from_inside(inside, center, max_r, segs=64):
    """Star-shaped boundary from an inside(u, v) predicate via bisection along rays."""
    pts = []
    for j in range(segs):
        a = (j / segs) * math.pi * 2
        ca, sa = math.cos(a), math.sin(a)
        lo, hi = 0.0, max_r
        for _ in range(30):
            mid = (lo + hi) / 2
            if inside(center[0] + ca * mid, center[1] + sa * mid):
                lo = mid
            else:
                hi = mid
        pts.append((center[0] + ca * lo, center[1] + sa * lo))

    def bnd(phi):
        f = ((phi / (math.pi * 2)) * segs) % segs
        j = int(math.floor(f))
        w = f - j
        p, q = pts[j % segs], pts[(j + 1) % segs]
        return (p[0] + (q[0] - p[0]) * w, p[1] + (q[1] - p[1]) * w)

    return bnd


def wrap_emblem(inside, mapping, center=(0.0, 0.0), max_r=0.2, segs=64, rings=6, h_top=0.012, h_bot=-0.01):
    """Raised flat-topped relief of a 2D region wrapped onto a surface via mapping(u, v, h)."""
    bnd = boundary_from_inside(inside, center, max_r, segs)
    pos = [mapping(center[0], center[1], h_top)]
    for k in range(1, rings + 1):
        rho = k / rings
        for j in range(segs):
            b = bnd((j / segs) * math.pi * 2)
            pos.append(mapping(center[0] + (b[0] - center[0]) * rho, center[1] + (b[1] - center[1]) * rho, h_top))
    for j in range(segs):
        b = bnd((j / segs) * math.pi * 2)
        pos.append(mapping(b[0], b[1], h_bot))

    def ring(k, j):
        return 1 + (k - 1) * segs + (j % segs)

    idx = []
    for j in range(segs):
        idx += [0, ring(1, j), ring(1, j + 1)]
    for k in range(1, rings):
        for j in range(segs):
            idx += [ring(k, j), ring(k + 1, j), ring(k + 1, j + 1), ring(k, j), ring(k + 1, j + 1), ring(k, j + 1)]
    sk = 1 + rings * segs
    for j in range(segs):
        r0, r1 = ring(rings, j), ring(rings, j + 1)
        s0, s1 = sk + j, sk + ((j + 1) % segs)
        idx += [r0, s0, r1, r1, s0, s1]
    nrm = accumulate_normals(pos, idx)
    out = v_sub(mapping(center[0], center[1], h_top), mapping(center[0], center[1], h_bot))
    if v_dot(nrm[0], out) < 0:
        for t in range(0, len(idx), 3):
            idx[t + 1], idx[t + 2] = idx[t + 2], idx[t + 1]
        nrm = [v_scale(n, -1) for n in nrm]
    return Geom(pos, nrm, idx)


def loft(rings, segs, frame_at, radius_at, smooth_normals=False, normal_h=None):
    """High-res organic loft along a spine (Geo.loft); returns Geom + per-vertex ring t."""
    nr = len(rings)
    cols = segs + 1
    pos, ring_t = [], []
    frames, radii = [], []
    for i in range(nr):
        t = rings[i]
        f, r = frame_at(t), radius_at(t)
        frames.append(f)
        radii.append(r)
        for j in range(segs + 1):
            th = (j / segs) * math.pi * 2
            sx, cz = math.sin(th) * r[0], math.cos(th) * r[1]
            pos.append(v_add(f["p"], v_add(v_scale(f["X"], sx), v_scale(f["Z"], cz))))
            ring_t.append(t)

    def ring_point(fr, rr, th):
        sx, cz = math.sin(th) * rr[0], math.cos(th) * rr[1]
        return v_add(fr["p"], v_add(v_scale(fr["X"], sx), v_scale(fr["Z"], cz)))

    t_min, t_max = rings[0], rings[-1]
    hd = normal_h or (t_max - t_min) * 2e-4
    nrm = []
    for i in range(nr):
        f, r = frames[i], radii[i]
        pole = max(r[0], r[1]) < 1e-5
        fa = fb = ra = rb = None
        dt = 1.0
        if smooth_normals and not pole:
            t = rings[i]
            ta, tb = max(t - hd, t_min), min(t + hd, t_max)
            fa, fb = frame_at(ta), frame_at(tb)
            ra, rb = radius_at(ta), radius_at(tb)
            dt = tb - ta
        for j in range(segs + 1):
            if pole:
                n = v_scale(f["T"], -1) if i < nr / 2 else f["T"]
            else:
                th = ((j % segs) / segs) * math.pi * 2
                c, s = math.cos(th), math.sin(th)
                dth = v_sub(v_scale(f["X"], c * r[0]), v_scale(f["Z"], s * r[1]))
                ds = v_scale(v_sub(ring_point(fb, rb, th), ring_point(fa, ra, th)), 1.0 / dt)
                if v_len(ds) < 1e-9:
                    ds = f["T"]
                n = v_norm(v_cross(ds, dth))
                if v_dot(n, v_sub(ring_point(f, r, th), f["p"])) < 0:
                    n = v_scale(n, -1)
            nrm.append(n)
    idx = []
    for i in range(nr - 1):
        for j in range(segs):
            a = i * cols + j
            b, c = a + 1, a + cols
            d = c + 1
            idx += [a, c, b, b, c, d]
    fix_winding(pos, idx, nrm)
    g = Geom(pos, nrm, idx)
    g.ring_t = ring_t
    return g


def stubby_arm(length=0.42, radius=0.112, pivot=0.07, flatten=0.86, droop=0.035, rings=28, segs=28):
    rs = [0.5 - 0.5 * math.cos(math.pi * (i / rings)) for i in range(rings + 1)]

    def frame_at(t):
        x = t * length - pivot
        y = -droop * t * t
        dy = -2 * droop * t / length
        tt = v_norm((1.0, dy, 0.0))
        xx = v_norm(v_cross((0.0, 0.0, 1.0), tt))
        return {"p": (x, y, 0.0), "X": xx, "Z": (0.0, 0.0, 1.0), "T": tt}

    def radius_at(t):
        r = radius * (max(math.sin(math.pi * t), 0.0) ** 0.52) * (1 - 0.24 * t)
        return (r, r * flatten)

    return loft(rs, segs, frame_at, radius_at, smooth_normals=True)


# --------------------------------------------------------------------------
# Kit: rigidly transformed parts with stall material channels (Geo.mergeEx)
# --------------------------------------------------------------------------

MAT = {"solid": 0, "interior": 1, "hot": 2, "paper": 3, "pip": 4, "gold": 5, "cloth": 6}


def col(h, e=0.0):
    r, g, b = hex_rgb(h)
    return (r, g, b, e)


class Kit:
    def __init__(self):
        self.parts = []

    def add(self, geo, matrix=None, color=(1.0, 1.0, 1.0, 0.0), color_fn=None, mat=0, pip=0, ow=1.0):
        self.parts.append(
            {"geo": geo, "matrix": matrix or m_ident(), "color": color, "color_fn": color_fn, "mat": mat, "pip": pip, "ow": ow}
        )
        return self

    def box(self, c, h, color, r=None, seg=2, taper=None, ry=0.0, rx=0.0, rz=0.0, **o):
        rr = r if r is not None else min(0.035, h[0] * 0.45, h[1] * 0.45, h[2] * 0.45)
        g = rounded_box(h[0], h[1], h[2], rr, seg, taper)
        return self.add(g, m_trs(c, ry, rx, rz), color, **o)

    def tube(self, pts, color, matrix=None, rx=0.05, ry=None, segs=12, e=1.0, closed=False, radius_fn=None, **o):
        g = tube(pts, rx=rx, ry=ry, segs=segs, e=e, closed=closed, radius_fn=radius_fn)
        return self.add(g, matrix, color, **o)

    def lathe(self, profile, p, color, matrix=None, segs=28, ry=0.0, rx=0.0, rz=0.0, **o):
        g = lathe_smooth(profile, segs)
        return self.add(g, matrix or m_trs(p, ry, rx, rz), color, **o)

    def sphere(self, p, r, color, sy=1.0, seg_u=16, seg_v=10, **o):
        return self.add(superellipsoid(r, r * sy, r, 1, 1, seg_u, seg_v), m_translate(p), color, **o)

    def merge(self, other, matrix):
        for p in other.parts:
            q = dict(p)
            q["matrix"] = m_mul(matrix, p["matrix"])
            self.parts.append(q)
        return self

    def build(self):
        """Flatten to arrays: pos, nrm, idx, color(rgba), mat, ow, uv."""
        pos, nrm, idx, cols, mats, ows, uvs = [], [], [], [], [], [], []
        for part in self.parts:
            g, m = part["geo"], part["matrix"]
            vo = len(pos)
            for v in range(len(g.pos)):
                p = m_point(m, g.pos[v])
                pos.append(p)
                nrm.append(v_norm(m_dir(m, g.nrm[v])))
                cols.append(part["color_fn"](p) if part["color_fn"] else part["color"])
                mats.append(float(part["mat"]))
                ows.append(float(part["ow"]))
                uvs.append(g.uv[v] if g.uv else (float(part["pip"]), 0.0))
            idx += [i + vo for i in g.idx]
        return {"pos": pos, "nrm": nrm, "idx": idx, "color": cols, "mat": mats, "ow": ows, "uv": uvs}


def bounds_y(built):
    ys = [p[1] for p in built["pos"]]
    return (min(ys), max(ys)) if ys else (0.0, 0.0)


# --------------------------------------------------------------------------
# Blender bridge
# --------------------------------------------------------------------------


def to_blender(p):
    """Study space (+Y up, +Z front) -> Blender (+Z up, -Y front)."""
    return (p[0], -p[2], p[1])


def matrix_to_blender(m):
    """Conjugate a study-space 4x4 into Blender space (C * M * C^-1)."""
    import mathutils

    c = mathutils.Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
    return c @ mathutils.Matrix(m) @ c.inverted()


def reset_scene():
    import bpy

    bpy.ops.wm.read_factory_settings(use_empty=True)
    for coll in (bpy.data.meshes, bpy.data.materials, bpy.data.objects):
        for block in list(coll):
            coll.remove(block)


def vertex_color_material(name):
    """Simple Principled material driven by the COLOR_0 attribute (for DCC preview only;
    Godot overrides every surface with the Edo toon ShaderMaterials)."""
    import bpy

    mat = bpy.data.materials.get(name)
    if mat:
        return mat
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    attr = nt.nodes.new("ShaderNodeVertexColor")
    attr.layer_name = "Col"
    nt.links.new(attr.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.9
    return mat


def empty(name, p=(0.0, 0.0, 0.0), parent=None, matrix=None):
    import bpy

    ob = bpy.data.objects.new(name, None)
    ob.empty_display_size = 0.1
    bpy.context.scene.collection.objects.link(ob)
    if parent is not None:
        ob.parent = parent
    ob.matrix_basis = matrix_to_blender(matrix if matrix is not None else m_translate(p))
    return ob


def build_object(name, data, parent=None, matrix=None, material="edo_toon", flip_uv=True):
    """Create a mesh object from flattened study-space arrays.

    data: dict(pos, nrm, idx, color?, uv?, uv2?) — uv / uv2 hold the values the
    Godot shader should read (V is pre-flipped because glTF stores 1 - v).
    matrix: study-space local transform; vertices are given in that local space.
    """
    import bpy
    import numpy as np

    me = bpy.data.meshes.new(name)
    verts = [to_blender(p) for p in data["pos"]]
    idx = data["idx"]
    faces = [(idx[i], idx[i + 1], idx[i + 2]) for i in range(0, len(idx), 3)]
    me.from_pydata(verts, [], faces)
    me.update()
    me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    nloops = len(me.loops)
    loop_vi = np.empty(nloops, dtype=np.int64)
    me.loops.foreach_get("vertex_index", loop_vi)

    def set_uv(layer_name, values):
        arr = np.asarray(values, dtype=np.float32).reshape(-1, 2).copy()
        if flip_uv:
            arr[:, 1] = 1.0 - arr[:, 1]
        layer = me.uv_layers.new(name=layer_name)
        layer.data.foreach_set("uv", arr[loop_vi].ravel())

    set_uv("UVMap", data.get("uv") or [(0.0, 0.0)] * len(verts))
    if data.get("uv2") is not None:
        set_uv("UV2", data["uv2"])
    colors = data.get("color") or [(1.0, 1.0, 1.0, 1.0)] * len(verts)
    ca = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    ca.data.foreach_set("color", np.asarray(colors, dtype=np.float32).ravel())
    me.color_attributes.active_color = ca
    me.normals_split_custom_set_from_vertices([to_blender(n) for n in data["nrm"]])
    me.materials.append(vertex_color_material(material))
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    if parent is not None:
        ob.parent = parent
    ob.matrix_basis = matrix_to_blender(matrix if matrix is not None else m_ident())
    return ob


def kit_object(name, kit, parent=None):
    """Kit (stall channel layout) -> mesh object at the parent's origin."""
    b = kit.build()
    data = {
        "pos": b["pos"],
        "nrm": b["nrm"],
        "idx": b["idx"],
        "color": b["color"],
        "uv": b["uv"],
        "uv2": list(zip(b["mat"], b["ow"])),
    }
    return build_object(name, data, parent=parent)


def export_glb(path):
    import os

    import bpy

    os.makedirs(os.path.dirname(os.path.abspath(path)), exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=path,
        export_format="GLB",
        use_selection=False,
        export_apply=True,
        export_yup=True,
        export_normals=True,
        export_texcoords=True,
        export_tangents=False,
        export_vertex_color="ACTIVE",
        export_all_vertex_colors=False,
        export_materials="EXPORT",
        export_image_format="NONE",
        export_cameras=False,
        export_lights=False,
        export_animations=False,
        export_skins=False,
        export_morph=False,
        export_extras=True,
    )
    print("[edo] exported %s (%d bytes)" % (path, os.path.getsize(path)))


def out_path(default_rel):
    """--out=PATH after `--` on the Blender command line, else repo-relative default."""
    import os
    import sys

    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for a in argv:
        if a.startswith("--out="):
            return os.path.abspath(a[len("--out="):])
    repo = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
    return os.path.join(repo, default_rel)
