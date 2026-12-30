"""blender -b -t 2 -P agents/assets/rust_mantle.py
Rigged Rust Mantle (Fugitive starting class) character mesh, metres, +Y front (+Z up).
Exports Godot 4.8-ready GLB with 23-bone humanoid Armature (Skeleton3D) and vertex colors.
"""
import bpy as b
import random
from math import sin, cos, pi, exp, sqrt
from pathlib import Path
from mathutils import Vector

b.ops.wm.read_factory_settings(use_empty=True)
r = random.Random(71)

V = []      # vertex positions
F = []      # face index tuples
C = []      # linear RGBA vertex colors
W = []      # per-vertex dict[bone_name, weight]
glow_l = [] # face indices using emissive 'Rylm eye cyan' material
glow_r = [] # face indices using emissive 'Rylm eye gold' material

rust = 'a04930'
edge = 'c4794c'
wool = '89725a'
mud = '493932'
leather = '593a2c'
boot_cuff = '472d22'
dark = '1d1718'
flax = 'd3ae79'


def hex_to_lin(col, v=1.0):
    return tuple(min(1.0, max(0.0, (x / 255.0) ** 2.2 * v)) for x in bytes.fromhex(col)) + (1.0,)


def rgb_to_lin(rgb):
    return tuple(min(1.0, max(0.0, c ** 2.2)) for c in rgb) + (1.0,)


def norm_weights(wd):
    total = sum(v for v in wd.values() if v > 1e-4)
    if total <= 1e-6:
        return {'Spine': 1.0}
    return {k: v / total for k, v in wd.items() if v > 1e-4}


def smoothstep(e0, e1, x):
    if e1 == e0:
        return 1.0 if x >= e1 else 0.0
    t = max(0.0, min(1.0, (x - e0) / (e1 - e0)))
    return t * t * (3.0 - 2.0 * t)


def vertex(p, col, v=1.0, weights=None):
    V.append(p)
    if isinstance(col, str):
        C.append(hex_to_lin(col, v))
    else:
        C.append(rgb_to_lin(tuple(c * v for c in col)))
    W.append(norm_weights(weights or {'Spine': 1.0}))


def sheet(n, m, point, col, closed=True, weight_fn=None, color_fn=None, jitter=True):
    base = len(V)
    for j in range(m):
        t = j / (m - 1) if m > 1 else 0.0
        for i in range(n):
            u = i / (n if closed else max(1, n - 1))
            p = point(u, t)
            c = color_fn(u, t, p) if color_fn else col
            jv = r.uniform(0.84, 1.12) if jitter else 1.0
            wt = weight_fn(u, t, p) if weight_fn else {'Spine': 1.0}
            vertex(p, c, jv, wt)
            if j and (i or closed):
                a = base + j * n + i
                d = base + j * n + (i - 1) % n
                F.append((d - n, a - n, a, d))


def loft(col, rows, fold=0.0, n=24, weight_fn=None, cap_bottom=True, cap_top=True):
    def point(u, t):
        idx = round(t * (len(rows) - 1))
        z, x, y, w, h = rows[idx]
        a = 2 * pi * u
        q = 1.0 + fold * (sin(9 * a + 3 * t) + 0.55 * sin(6 * a - 4 * t) + 0.36 * cos(15 * a + t))
        return x + w * sin(a) * q, y - h * cos(a) * q, z + fold * 0.10 * sin(4 * a + t * 7)

    k = len(V)
    sheet(n, len(rows), point, col, closed=True, weight_fn=weight_fn)
    if cap_bottom:
        F.append(tuple(reversed(range(k, k + n))))
    if cap_top:
        F.append(tuple(range(len(V) - n, len(V))))


def bead(col, x, y, z, w, h, l, n=12, tilt=0.0, weights=None, glow_slot=None, jitter=True):
    start = len(F)

    def point(u, t):
        a = u * 2 * pi
        v = (t - 0.5) * 3.13
        dx = w * sin(a) * cos(v)
        return x + dx, y - h * cos(a) * cos(v), z + l * sin(v) + dx * tilt

    wf = (lambda u, t, p: weights) if weights else None
    sheet(n, 9, point, col, closed=True, weight_fn=wf, jitter=jitter)
    if glow_slot == 'L':
        glow_l.extend(range(start, len(F)))
    elif glow_slot == 'R':
        glow_r.extend(range(start, len(F)))


def thread(col, p, q, w, weights=None):
    p = Vector(p)
    q = Vector(q)
    d = (q - p).normalized()
    h = d.orthogonal().normalized()
    k = d.cross(h)
    wf = (lambda u, t, pt: weights) if weights else None
    sheet(6, 2, lambda u, t: tuple(p.lerp(q, t) + w * (h * cos(2 * pi * u) + k * sin(2 * pi * u))), col, weight_fn=wf)


# --- Weight helper functions ---
def side_tag(s):
    # Facing +Y with +Z up: -X is character Left (.L), +X is character Right (.R)
    return 'L' if s < 0 else 'R'


def leg_weights(s):
    tag = side_tag(s)
    up = f'UpperLeg.{tag}'
    lo = f'LowerLeg.{tag}'
    ft = f'Foot.{tag}'
    to = f'Toes.{tag}'

    def fn(u, t, p):
        z, y = p[2], p[1]
        if z < 0.12:
            toe_w = smoothstep(0.10, 0.15, y)
            return {ft: 1.0 - toe_w, to: toe_w}
        if z < 0.19:
            f_w = 1.0 - smoothstep(0.11, 0.18, z)
            return {ft: f_w, lo: 1.0 - f_w}
        if z < 0.45:
            return {lo: 1.0}
        if z < 0.58:
            u_w = smoothstep(0.45, 0.57, z)
            return {lo: 1.0 - u_w, up: u_w}
        if z < 0.86:
            return {up: 1.0}
        h_w = smoothstep(0.84, 0.94, z)
        return {up: 1.0 - h_w, 'Hips': h_w}

    return fn


def arm_weights(s):
    tag = side_tag(s)
    sh = f'Shoulder.{tag}'
    ua = f'UpperArm.{tag}'
    la = f'LowerArm.{tag}'
    ha = f'Hand.{tag}'

    def fn(u, t, p):
        z = p[2]
        if z < 0.855:
            return {ha: 1.0}
        if z < 0.90:
            h_w = 1.0 - smoothstep(0.855, 0.90, z)
            return {ha: h_w, la: 1.0 - h_w}
        if z < 1.08:
            return {la: 1.0}
        if z < 1.19:
            u_w = smoothstep(1.08, 1.19, z)
            return {la: 1.0 - u_w, ua: u_w}
        if z < 1.35:
            return {ua: 1.0}
        s_w = smoothstep(1.34, 1.42, z)
        return {ua: 1.0 - s_w, sh: s_w * 0.7, 'Chest': s_w * 0.3}

    return fn


def torso_weights(u, t, p):
    z = p[2]
    if z < 0.94:
        return {'Hips': 1.0}
    if z < 1.08:
        sp = smoothstep(0.94, 1.08, z)
        return {'Hips': 1.0 - sp, 'Spine': sp}
    if z < 1.24:
        ch = smoothstep(1.14, 1.26, z)
        return {'Spine': 1.0 - ch, 'Chest': ch}
    if z < 1.40:
        return {'Chest': 1.0}
    nk = smoothstep(1.39, 1.47, z)
    return {'Chest': 1.0 - nk, 'Neck': nk}


def mantle_weights(u, t, p):
    x, y, z = p
    # Top collar follows Chest/Neck; lower rear drape blends into MantleBack + Shoulders
    if z > 1.40:
        nk = smoothstep(1.42, 1.50, z)
        return {'Chest': 1.0 - nk, 'Neck': nk}
    back_amt = smoothstep(0.02, -0.10, y) * smoothstep(1.38, 1.10, z)
    arm_amt = smoothstep(0.16, 0.28, abs(x)) * smoothstep(1.36, 1.16, z) * (1.0 - 0.5 * back_amt)
    tag = 'L' if x < 0 else 'R'
    wd = {'Chest': max(0.05, 1.0 - back_amt - arm_amt)}
    if back_amt > 0.01:
        wd['MantleBack'] = back_amt
    if arm_amt > 0.01:
        wd[f'UpperArm.{tag}'] = arm_amt * 0.75
        wd[f'Shoulder.{tag}'] = arm_amt * 0.25
    return wd


def head_weights(u, t, p):
    z = p[2]
    if z < 1.48:
        return {'Neck': 0.7, 'Chest': 0.3}
    if z < 1.54:
        hd = smoothstep(1.48, 1.54, z)
        return {'Neck': 1.0 - hd, 'Head': hd}
    return {'Head': 1.0}


# =====================================================================
# 1. LEGS, THICKER BOOTS (zero pant clipping), THINNER ARMS + WRISTBANDS
# =====================================================================
for s in (-1, 1):
    x = s * 0.116
    lw = leg_weights(s)
    aw = arm_weights(s)
    hand_w = {f'Hand.{side_tag(s)}': 1.0}

    # Pants: cleanly tapered inside the thicker boot shaft (starts at z=0.22 inside cuff)
    loft(mud, [(z, s * a, y, w, h) for z, a, y, w, h in [
        (0.22, 0.116, -0.004, 0.044, 0.050),
        (0.29, 0.117, -0.006, 0.052, 0.059),
        (0.40, 0.120, -0.012, 0.065, 0.074),
        (0.48, 0.120,  0.016, 0.063, 0.071),
        (0.51, 0.119,  0.018, 0.074, 0.081),
        (0.54, 0.119,  0.016, 0.067, 0.074),
        (0.61, 0.115,  0.008, 0.080, 0.088),
        (0.78, 0.094,  0.000, 0.093, 0.102),
        (0.94, 0.078,  0.000, 0.090, 0.102),
    ]], fold=0.036, n=24, weight_fn=lw)

    # Shin wraps: placed strictly ABOVE the thick boot cuff (z = 0.295..0.435)
    for i in range(4):
        z = 0.295 + i * 0.033
        w = 0.062 + 0.007 * sin(i * 0.7)
        loft(['705748', '826951', '665043'][i % 3], [
            (z, x, -0.008, w, 0.079),
            (z + 0.040, x, -0.009, w + 0.003, 0.081),
        ], fold=0.035, n=24, weight_fn=lw)

    # THICKER BOOTS: chunky sole, sturdy welt, wide shaft + rolled leather cuff hiding pant join
    for z, w, h, col in [(0.0, 0.082, 0.158, dark), (0.034, 0.080, 0.154, leather)]:
        loft(col, [
            (z, x, 0.060, w, h),
            (z + 0.024, x, 0.060, w, h),
            (z + 0.044, x, 0.058, w * 0.94, h * 0.96),
        ], fold=0.015, n=24, weight_fn=lw)

    loft(leather, [
        (0.068, x,  0.058, 0.078, 0.148),
        (0.102, x,  0.048, 0.076, 0.136),
        (0.152, x,  0.006, 0.074, 0.095),
        (0.205, x, -0.004, 0.079, 0.097),
        (0.255, x, -0.006, 0.084, 0.101),
        (0.292, x, -0.006, 0.087, 0.104),
    ], fold=0.025, n=24, weight_fn=lw)

    # Thick rolled/folded boot top cuff collar (adds real leather thickness & hides pant join)
    loft(boot_cuff, [
        (0.244, x, -0.006, 0.086, 0.103),
        (0.264, x, -0.006, 0.093, 0.110),
        (0.288, x, -0.006, 0.094, 0.111),
        (0.302, x, -0.006, 0.088, 0.105),
        (0.296, x, -0.006, 0.064, 0.076),
    ], fold=0.022, n=24, weight_fn=lw, cap_top=False)

    # THINNER ARMS (lean, hard-lived build — generous clearance under wrist bands)
    loft(mud, [(z, s * a, y, w, h) for z, a, y, w, h in [
        (0.865, 0.312, 0.050, 0.029, 0.033),
        (0.955, 0.305, 0.034, 0.035, 0.038),
        (1.045, 0.296, 0.018, 0.041, 0.044),
        (1.115, 0.282, 0.002, 0.044, 0.047),
        (1.145, 0.278, 0.000, 0.049, 0.052),
        (1.205, 0.264, 0.000, 0.053, 0.057),
        (1.320, 0.224, 0.000, 0.062, 0.068),
        (1.416, 0.188, 0.000, 0.056, 0.063),
    ]], fold=0.026, n=24, weight_fn=aw)

    # Wrist bands: aligned to arm centerline with >=1 cm radial clearance outside the thinner sleeve
    for i in range(5):
        frac0 = i / 5.0
        frac1 = (i + 1) / 5.0
        z0 = 0.878 + 0.034 * i
        z1 = z0 + 0.040
        cx0 = s * (0.311 - 0.015 * frac0)
        cx1 = s * (0.311 - 0.015 * frac1)
        cy0 = 0.048 - 0.030 * frac0
        cy1 = 0.048 - 0.030 * frac1
        rw0 = 0.044 + i * 0.0036
        rh0 = 0.047 + i * 0.0036
        loft(['957b60', 'b0926d', '80634d'][i % 3], [
            (z0, cx0, cy0, rw0, rh0),
            (z1, cx1, cy1, rw0 + 0.0032, rh0 + 0.0034),
        ], fold=0.030, n=24, weight_fn=aw)

    # Slimmer gloved hands matching thinner wrists
    bead(leather, 0.316 * s, 0.054, 0.834, 0.034, 0.047, 0.068, weights=hand_w)
    for i in range(4):
        bead(mud, 0.311 * s, 0.018 + i * 0.024, 0.782, 0.022, 0.013, 0.042 - 0.003 * abs(i - 2), weights=hand_w)
    bead(leather, 0.294 * s, 0.092, 0.820, 0.017, 0.020, 0.044, weights=hand_w)


# =====================================================================
# 2. TUNIC, BELT, POUCH
# =====================================================================
loft(wool, [(z, 0, 0, w, h) for z, w, h in [
    (0.702, 0.236, 0.155),
    (0.820, 0.210, 0.140),
    (0.970, 0.172, 0.120),
    (1.036, 0.167, 0.113),
    (1.076, 0.186, 0.126),
    (1.105, 0.168, 0.116),
    (1.300, 0.218, 0.137),
    (1.395, 0.236, 0.110),
    (1.460, 0.082, 0.078),
]], fold=0.060, n=64, weight_fn=torso_weights)

loft(leather, [(0.970, 0, 0, 0.190, 0.136), (1.046, 0, 0, 0.184, 0.132)], fold=0.025, n=48, weight_fn=torso_weights)
belt_w = {'Hips': 0.5, 'Spine': 0.5}
for z in (0.977, 1.040):
    thread('95704f', (-0.043, 0.141, z), (0.043, 0.141, z), 0.006, weights=belt_w)
for bx in (-0.043, 0.043):
    thread('95704f', (bx, 0.141, 0.977), (bx, 0.141, 1.040), 0.006, weights=belt_w)
pouch_w = {'Hips': 0.75, 'Spine': 0.25}
bead(leather, -0.160, 0.100, 0.938, 0.066, 0.050, 0.080, weights=pouch_w)
bead('744732', -0.160, 0.124, 0.968, 0.067, 0.040, 0.043, weights=pouch_w)
bead(flax, -0.159, 0.164, 0.954, 0.009, 0.006, 0.009, weights=pouch_w)


# =====================================================================
# 3. RUST MANTLE BLANKET + FRINGE + DARNED PATCH + NECK WRAPS
# =====================================================================
rag = [r.random() ** 4 * 0.087 for _ in range(144)]


def mantle(u, t):
    a = u * 2 * pi
    f = cos(a)
    x = sin(a)
    z = 0.975 - 0.275 * f - 0.26 * x + 0.037 * sin(5 * a) + rag[round(u * 144) % 144]
    pleat = 0.019 * sin(12 * a + t * 3) + 0.009 * sin(21 * a - t * 4) + 0.013 * sin(7 * a + 5 * t)
    w = 0.104 + 0.220 * min(1.0, t * 4.0) ** 0.62 + 0.058 * t + pleat
    h = 0.106 + 0.063 * min(1.0, t * 4.0) + 0.098 * t + pleat
    return w * x, -h * f - 0.052 * t * t, 1.51 + (z - 1.51) * t ** 1.46 + 0.011 * sin(8 * a + t * 4)


sheet(144, 32, lambda u, t: mantle(u, 1.0 - t), rust, weight_fn=mantle_weights)
for i in range(144):
    p = mantle(i / 144.0, 1.0)
    wt = mantle_weights(i / 144.0, 1.0, p)
    thread(edge if i % 4 == 0 else '773525', p, (p[0] + 0.006, p[1], p[2] - r.uniform(0.008, 0.056)), 0.0018, weights=wt)


def patch_pt(i, j):
    x, y, z = mantle(i / 144.0, j / 31.0)
    return x * 1.022, y * 1.03, z


sheet(11, 6, lambda u, t: patch_pt(4 + u * 10, 21 + t * 5), '724337', closed=False, weight_fn=mantle_weights)
for i in range(4, 15):
    for j in (21, 26):
        p0 = patch_pt(i, j - 0.22)
        p1 = patch_pt(i + 0.24, j + 0.23)
        thread(flax, p0, p1, 0.0016, weights=mantle_weights(0, 0, p0))

# Layered neck cowl / collar folds
for i in range(4):
    z = 1.409 + 0.036 * i
    w = 0.222 - 0.022 * i
    loft(['6d2c20', '923a26', 'b45131', '843522'][i], [
        (z, 0, 0.012, w, 0.180),
        (z + 0.022, 0, 0.012, w + 0.008, 0.191),
        (z + 0.051, 0, 0.012, w - 0.009, 0.172),
    ], fold=0.050, n=64, weight_fn=head_weights)


# =====================================================================
# 4. DEEPER OBSCURING HOOD + LEAN, HARD-LIVED FACE UNDERNEATH + EYES
# =====================================================================
# Outer hood extends further forward with a heavy overhanging brow lip (y up to ~0.205)
# and folds deeply inward into a pitch-dark interior shadow lining.
HOOD_PROFILE = [
    # (y, w, h, z, is_inner)
    (-0.186, 0.016, 0.024, 1.620, False),
    (-0.130, 0.112, 0.128, 1.640, False),
    (-0.042, 0.150, 0.170, 1.642, False),
    ( 0.058, 0.148, 0.168, 1.645, False),
    ( 0.148, 0.132, 0.148, 1.636, False),
    ( 0.192, 0.116, 0.126, 1.620, False),  # deep overhanging cowl rim
    ( 0.180, 0.100, 0.108, 1.616, True),   # rolled inner lip
    ( 0.118, 0.098, 0.112, 1.618, True),   # inner shadow tunnel
    ( 0.015, 0.106, 0.124, 1.624, True),   # deep back lining
]


def hood_pt(u, t):
    a = 2 * pi * u
    idx = round(t * (len(HOOD_PROFILE) - 1))
    y, w, h, z, is_inner = HOOD_PROFILE[idx]
    q = 1.0 + 0.052 * sin(7 * a + t * 3) + 0.038 * sin(4 * a - t * 3)
    # Brow overhang: top front (cos(a) > 0) projects further forward and dips slightly lower
    brow = max(0.0, cos(a))
    rim_factor = smoothstep(0.35, 0.65, t) * (1.0 - 0.55 * smoothstep(0.75, 1.0, t))
    y_over = 0.024 * brow * rim_factor
    z_dip = -0.018 * (brow ** 1.6) * rim_factor
    return w * sin(a) * q, y + y_over + 0.008 * sin(3 * a), z + z_dip + h * cos(a) * q


def hood_color(u, t, p):
    # Outer rust cloth transitions sharply at the rolled rim into pitch-dark shadow lining
    if t < 0.60:
        return rust
    if t < 0.72:
        # Darkened inner rim
        return (0.28, 0.11, 0.08)
    # Pitch-dark interior shadow cavity
    return (0.04, 0.025, 0.03)


sheet(64, len(HOOD_PROFILE), hood_pt, rust, closed=True, weight_fn=head_weights, color_fn=hood_color)

# Subtle worn overcast stitching along the outer hood rim (index 5 of 8)
rim_t = 5.0 / (len(HOOD_PROFILE) - 1)
for i in range(64):
    p0 = hood_pt(i / 64.0, rim_t)
    p1 = hood_pt((i + 0.62) / 64.0, rim_t)
    thread(edge, p0, p1, 0.0020, weights={'Head': 1.0})


# Sculpted LEAN, HARD-LIVED FACE recessed deep inside the hood shadow cavity
def face_point(u, t):
    # u in [0, 1) -> azimuth around head, phi=0 is FRONT (+Y)
    # Negative phi ensures outward-facing CCW normals: (-X) x (+Z) = +Y
    # t in [0, 1] -> vertical from lower neck (0) to crown (1)
    phi = -(u - 0.5) * 2.0 * pi
    s_phi = sin(phi)
    c_phi = cos(phi)
    front = max(0.0, c_phi)

    # Vertical coordinate: neck base z=1.475 -> chin z=1.532 -> mouth 1.564 -> nose 1.596 -> eyes 1.622 -> crown 1.718
    z = 1.475 + t * 0.243
    # Base lean cranium + jaw + neck profile
    if t < 0.24:
        # Lean neck rising into jaw
        nt = t / 0.24
        rx = 0.050 + 0.008 * nt
        ry = 0.054 + 0.010 * nt
        y_off = 0.024 + 0.016 * nt
    else:
        # Head ellipse with tapered angular lower jaw
        ht = (t - 0.24) / 0.76  # 0 at jaw base, 1 at crown
        v = (ht - 0.5) * pi
        jaw_taper = 0.70 + 0.30 * smoothstep(0.05, 0.52, ht)
        rx = 0.072 * cos(v) * jaw_taper
        ry = 0.086 * cos(v) * (0.86 + 0.14 * smoothstep(0.0, 0.45, ht))
        y_off = 0.048

    # Anatomical facial relief (front hemisphere only)
    relief = 0.0
    if front > 0.05:
        # 1. Prominent lean brow ridge (t ~ 0.67)
        brow_g = exp(-((t - 0.67) / 0.055) ** 2) * exp(-(phi / 0.55) ** 2)
        relief += 0.012 * brow_g

        # 2. Deeply recessed orbital sockets (t ~ 0.60, phi ~ +-0.30)
        for sign in (-1.0, 1.0):
            eye_g = exp(-((t - 0.60) / 0.048) ** 2) * exp(-((phi - sign * 0.30) / 0.18) ** 2)
            relief -= 0.016 * eye_g

        # 3. Narrow aquiline nose bridge + tip (t ~ 0.48..0.63, phi ~ 0)
        nose_bridge = exp(-((t - 0.555) / 0.072) ** 2) * exp(-(phi / 0.105) ** 2)
        nose_tip = exp(-((t - 0.492) / 0.036) ** 2) * exp(-(phi / 0.125) ** 2)
        relief += 0.019 * nose_bridge + 0.018 * nose_tip
        # Nostril wings
        for sign in (-1.0, 1.0):
            ala = exp(-((t - 0.482) / 0.024) ** 2) * exp(-((phi - sign * 0.15) / 0.08) ** 2)
            relief += 0.006 * ala

        # 4. High gaunt cheekbones (t ~ 0.51, phi ~ +-0.46)
        for sign in (-1.0, 1.0):
            cheek_bone = exp(-((t - 0.515) / 0.055) ** 2) * exp(-((phi - sign * 0.45) / 0.20) ** 2)
            relief += 0.010 * cheek_bone
            # Hollow sunken cheeks underneath (hard-lived gauntness)
            hollow = exp(-((t - 0.385) / 0.068) ** 2) * exp(-((phi - sign * 0.41) / 0.21) ** 2)
            relief -= 0.012 * hollow

        # 5. Thin set lips + mouth crease (t ~ 0.385)
        upper_lip = exp(-((t - 0.402) / 0.018) ** 2) * exp(-(phi / 0.22) ** 2)
        mouth_line = exp(-((t - 0.382) / 0.010) ** 2) * exp(-(phi / 0.24) ** 2)
        lower_lip = exp(-((t - 0.364) / 0.018) ** 2) * exp(-(phi / 0.20) ** 2)
        relief += 0.007 * upper_lip - 0.006 * mouth_line + 0.0065 * lower_lip

        # 6. Narrow angular chin & jawline (t ~ 0.275)
        chin = exp(-((t - 0.275) / 0.045) ** 2) * exp(-(phi / 0.23) ** 2)
        relief += 0.012 * chin

    x = rx * s_phi
    y = y_off + (ry + relief) * c_phi
    return (x, y, z)


def face_color(u, t, p):
    # Deep obscuring hood shadow over brow, eye sockets, temples, and sides;
    # weathered pale-ash skin emerges on the lower nose, gaunt cheekbones, lips, and chin.
    phi = -(u - 0.5) * 2.0 * pi
    front = max(0.0, cos(phi))

    # Hood shadow curtain: pitch-dark above t=0.58 (eyes/brow/forehead),
    # gradually revealing weathered skin on lower face (t=0.25..0.55)
    lit_z = 1.0 - smoothstep(0.44, 0.61, t)
    lit_front = smoothstep(0.22, 0.85, front)
    # Deepen shadow in eye sockets, under nose, mouth crease, and cheek hollows
    socket_dark = 0.0
    for sign in (-1.0, 1.0):
        socket_dark += exp(-((t - 0.60) / 0.068) ** 2) * exp(-((phi - sign * 0.30) / 0.25) ** 2)
    hollow_dark = 0.0
    for sign in (-1.0, 1.0):
        hollow_dark += 0.42 * exp(-((t - 0.385) / 0.065) ** 2) * exp(-((phi - sign * 0.41) / 0.23) ** 2)
    mouth_dark = 0.55 * exp(-((t - 0.382) / 0.014) ** 2) * exp(-(phi / 0.25) ** 2)
    under_nose = 0.46 * exp(-((t - 0.452) / 0.022) ** 2) * exp(-(phi / 0.16) ** 2)
    neck_dark = 1.0 - smoothstep(0.14, 0.26, t)

    # Subtle highlight on nose bridge/tip, gaunt cheekbones, and angular chin
    nose_catch = 0.34 * exp(-((t - 0.495) / 0.045) ** 2) * exp(-(phi / 0.13) ** 2)
    chin_catch = 0.30 * exp(-((t - 0.280) / 0.055) ** 2) * exp(-(phi / 0.26) ** 2)
    cheek_catch = 0.0
    for sign in (-1.0, 1.0):
        cheek_catch += 0.24 * exp(-((t - 0.51) / 0.052) ** 2) * exp(-((phi - sign * 0.44) / 0.20) ** 2)

    vis = lit_z * lit_front * (1.0 - 0.72 * neck_dark)
    vis = max(0.0, min(1.0, vis + nose_catch + chin_catch + cheek_catch - socket_dark - hollow_dark - mouth_dark - under_nose))

    # Blend from pitch-black hood shadow (#080506) to weathered, hard-lived pale skin (#c7a68f)
    sh_r, sh_g, sh_b = 0.025, 0.018, 0.020
    sk_r, sk_g, sk_b = 0.78, 0.65, 0.56
    return (
        sh_r + (sk_r - sh_r) * vis,
        sh_g + (sk_g - sh_g) * vis,
        sh_b + (sk_b - sh_b) * vis,
    )


sheet(48, 36, face_point, dark, closed=True, weight_fn=head_weights, color_fn=face_color, jitter=False)

# Glowing pale multicolored Rylmwalker eyes recessed inside the deeply shadowed eye sockets
for s, col, slot in ((-1, '6bece4', 'L'), (1, 'f5b572', 'R')):
    # Socket shadow ring + narrow intense glowing eye (sits cleanly in front of recessed socket at y~0.118)
    bead('090607', 0.023 * s, 0.118, 1.621, 0.017, 0.008, 0.009, n=16, tilt=0.14 * s, weights={'Head': 1.0}, jitter=False)
    bead(col, 0.023 * s, 0.125, 1.621, 0.0115, 0.0044, 0.0044, n=16, tilt=0.14 * s, weights={'Head': 1.0}, glow_slot=slot, jitter=False)


# =====================================================================
# 5. BUILD MESH + 23-BONE HUMANOID ARMATURE (Skeleton3D) + EXPORT GLB
# =====================================================================
mesh = b.data.meshes.new('Blanket and travel clothes')
mesh.from_pydata(V, [], F)
mesh.update()

obj = b.data.objects.new('Rust Mantle', mesh)
b.context.collection.objects.link(obj)

# Vertex colors
attr = mesh.color_attributes.new(name='Color', type='FLOAT_COLOR', domain='POINT')
for c_item, val in zip(attr.data, C):
    c_item.color = val

# Materials (glTF 2.0 emissiveFactor is per-material; keep base dark + emission <=0.9 so hues never clip to white)
MAT_SPECS = [
    ('Worn cloth',     0.89, None,                    0.0),
    ('Rylm eye cyan',  0.22, (0.14, 0.90, 0.94, 1.0), 0.92),
    ('Rylm eye gold',  0.22, (0.98, 0.60, 0.18, 1.0), 0.92),
]
for name, rough, emis_col, emis_str in MAT_SPECS:
    mat = b.data.materials.new(name)
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    links = mat.node_tree.links
    shader = nodes.get('Principled BSDF')
    shader.inputs['Roughness'].default_value = rough
    if emis_col is None:
        vcol = nodes.new('ShaderNodeVertexColor')
        vcol.layer_name = 'Color'
        links.new(vcol.outputs['Color'], shader.inputs['Base Color'])
    else:
        shader.inputs['Base Color'].default_value = (0.04, 0.04, 0.04, 1.0)
        shader.inputs['Emission Color'].default_value = emis_col
        shader.inputs['Emission Strength'].default_value = emis_str
    obj.data.materials.append(mat)

for p in mesh.polygons:
    p.use_smooth = True
for idx in glow_l:
    mesh.polygons[idx].material_index = 1
for idx in glow_r:
    mesh.polygons[idx].material_index = 2

# --- Armature (23-bone humanoid Skeleton3D) ---
arm_data = b.data.armatures.new('Skeleton')
arm_obj = b.data.objects.new('Armature', arm_data)
b.context.collection.objects.link(arm_obj)

b.context.view_layer.objects.active = arm_obj
b.ops.object.mode_set(mode='EDIT')

BONES = [
    # (name, parent, head, tail)
    ('Root',       None,        ( 0.000,  0.000, 0.000), ( 0.000,  0.000, 0.140)),
    ('Hips',       'Root',      ( 0.000,  0.000, 0.940), ( 0.000,  0.000, 1.040)),
    ('Spine',      'Hips',      ( 0.000,  0.000, 1.040), ( 0.000,  0.000, 1.220)),
    ('Chest',      'Spine',     ( 0.000,  0.000, 1.220), ( 0.000,  0.000, 1.420)),
    ('Neck',       'Chest',     ( 0.000,  0.000, 1.420), ( 0.000,  0.015, 1.520)),
    ('Head',       'Neck',      ( 0.000,  0.015, 1.520), ( 0.000,  0.030, 1.720)),
    ('MantleBack', 'Chest',     ( 0.000, -0.100, 1.380), ( 0.000, -0.180, 0.880)),

    # Left side (-X when facing +Y)
    ('Shoulder.L', 'Chest',     (-0.055,  0.000, 1.375), (-0.185,  0.000, 1.395)),
    ('UpperArm.L', 'Shoulder.L',(-0.185,  0.000, 1.395), (-0.278,  0.000, 1.135)),
    ('LowerArm.L', 'UpperArm.L',(-0.278,  0.000, 1.135), (-0.312,  0.050, 0.865)),
    ('Hand.L',     'LowerArm.L',(-0.312,  0.050, 0.865), (-0.314,  0.055, 0.765)),

    # Right side (+X when facing +Y)
    ('Shoulder.R', 'Chest',     ( 0.055,  0.000, 1.375), ( 0.185,  0.000, 1.395)),
    ('UpperArm.R', 'Shoulder.R',( 0.185,  0.000, 1.395), ( 0.278,  0.000, 1.135)),
    ('LowerArm.R', 'UpperArm.R',( 0.278,  0.000, 1.135), ( 0.312,  0.050, 0.865)),
    ('Hand.R',     'LowerArm.R',( 0.312,  0.050, 0.865), ( 0.314,  0.055, 0.765)),

    # Left leg
    ('UpperLeg.L', 'Hips',      (-0.100,  0.000, 0.920), (-0.119,  0.015, 0.510)),
    ('LowerLeg.L', 'UpperLeg.L',(-0.119,  0.015, 0.510), (-0.116,  0.000, 0.140)),
    ('Foot.L',     'LowerLeg.L',(-0.116,  0.000, 0.140), (-0.116,  0.120, 0.040)),
    ('Toes.L',     'Foot.L',    (-0.116,  0.120, 0.040), (-0.116,  0.200, 0.030)),

    # Right leg
    ('UpperLeg.R', 'Hips',      ( 0.100,  0.000, 0.920), ( 0.119,  0.015, 0.510)),
    ('LowerLeg.R', 'UpperLeg.R',( 0.119,  0.015, 0.510), ( 0.116,  0.000, 0.140)),
    ('Foot.R',     'LowerLeg.R',( 0.116,  0.000, 0.140), ( 0.116,  0.120, 0.040)),
    ('Toes.R',     'Foot.R',    ( 0.116,  0.120, 0.040), ( 0.116,  0.200, 0.030)),
]

ebones = {}
for bname, parent_name, head, tail in BONES:
    eb = arm_data.edit_bones.new(bname)
    eb.head = Vector(head)
    eb.tail = Vector(tail)
    if parent_name:
        eb.parent = ebones[parent_name]
    ebones[bname] = eb

b.ops.object.mode_set(mode='OBJECT')

# Parent mesh to armature + attach Armature modifier
obj.parent = arm_obj
mod = obj.modifiers.new(name='Armature', type='ARMATURE')
mod.object = arm_obj

# Create vertex groups and assign exact normalized weights
vgroups = {bname: obj.vertex_groups.new(name=bname) for bname, _, _, _ in BONES}
for vi, wd in enumerate(W):
    for bname, wt in wd.items():
        if bname in vgroups and wt > 1e-4:
            vgroups[bname].add([vi], wt, 'REPLACE')

print('Triangles', sum(len(f) - 2 for f in F), 'Bones', len(BONES))
b.ops.export_scene.gltf(
    filepath=str(Path(__file__).with_suffix('.glb')),
    export_vertex_color='ACTIVE',
    export_yup=True,
    export_skins=True,
    export_all_influences=False,
)
