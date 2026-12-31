"""blender -b -t 2 -P agents/assets/rust_mantle.py
Rigged Rust Mantle (Fugitive starting class) character mesh (r3), metres, +Y front (+Z up).
Exports Godot 4.8-ready GLB with 28-bone humanoid + cloth Armature (Skeleton3D) and vertex colors.
"""
import bpy as b
import random
from math import sin, cos, pi, exp, atan2
from pathlib import Path
from mathutils import Vector

b.ops.wm.read_factory_settings(use_empty=True)
r = random.Random(71)

V = []         # vertex positions
F = []         # face index tuples
C = []         # linear RGBA vertex colors
W = []         # per-vertex dict[bone_name, weight]
glow_l = []    # face indices using emissive 'Rylm eye cyan' material
glow_r = []    # face indices using emissive 'Rylm eye gold' material
shadow_f = []  # face indices using matte 'Hood shadow' material (zero specular)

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
    # Keep top 4 influences (glTF 2.0 / Godot 4 standard) and normalize
    items = sorted(((k, v) for k, v in wd.items() if v > 1e-4), key=lambda kv: -kv[1])[:4]
    total = sum(v for _, v in items)
    if total <= 1e-6:
        return {'Spine': 1.0}
    return {k: v / total for k, v in items}


def smoothstep(e0, e1, x):
    if e1 == e0:
        return 1.0 if x >= e1 else 0.0
    t = max(0.0, min(1.0, (x - e0) / (e1 - e0)))
    return t * t * (3.0 - 2.0 * t)


def resample_rows(rows, target_count):
    """Smoothly resample loft control rows using Catmull-Rom interpolation for dense joint loops."""
    n = len(rows)
    if n < 2 or target_count <= n:
        return list(rows)
    out = []
    for k in range(target_count):
        s = (k / (target_count - 1)) * (n - 1)
        i1 = min(n - 2, int(s))
        t = s - i1
        i0 = max(0, i1 - 1)
        i2 = min(n - 1, i1 + 1)
        i3 = min(n - 1, i1 + 2)
        t2 = t * t
        t3 = t2 * t
        row = []
        for c in range(len(rows[0])):
            p0, p1, p2, p3 = rows[i0][c], rows[i1][c], rows[i2][c], rows[i3][c]
            val = 0.5 * (
                (2.0 * p1)
                + (-p0 + p2) * t
                + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2
                + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3
            )
            row.append(val)
        out.append(tuple(row))
    return out


def vertex(p, col, v=1.0, weights=None):
    V.append(p)
    if isinstance(col, str):
        C.append(hex_to_lin(col, v))
    else:
        C.append(rgb_to_lin(tuple(c * v for c in col)))
    W.append(norm_weights(weights or {'Spine': 1.0}))


def sheet(n, m, point, col, closed=True, weight_fn=None, color_fn=None, jitter=True, face_tag_fn=None):
    base = len(V)
    for j in range(m):
        t = j / (m - 1) if m > 1 else 0.0
        for i in range(n):
            u = i / (n if closed else max(1, n - 1))
            p = point(u, t)
            c = color_fn(u, t, p) if color_fn else col
            jv = r.uniform(0.86, 1.10) if jitter else 1.0
            wt = weight_fn(u, t, p) if weight_fn else {'Spine': 1.0}
            vertex(p, c, jv, wt)
            if j and (i or closed):
                a = base + j * n + i
                d = base + j * n + (i - 1) % n
                fi = len(F)
                F.append((d - n, a - n, a, d))
                if face_tag_fn and face_tag_fn(u, t):
                    shadow_f.append(fi)


def loft(col, rows, fold=0.0, n=24, weight_fn=None, cap_bottom=True, cap_top=True, rings=0):
    use_rows = resample_rows(rows, rings) if rings > len(rows) else list(rows)

    def point(u, t):
        idx = round(t * (len(use_rows) - 1))
        z, x, y, w, h = use_rows[idx]
        a = 2 * pi * u
        q = 1.0 + fold * (sin(9 * a + 3 * t) + 0.55 * sin(6 * a - 4 * t) + 0.36 * cos(15 * a + t))
        return x + w * sin(a) * q, y - h * cos(a) * q, z + fold * 0.08 * sin(4 * a + t * 7)

    k = len(V)
    sheet(n, len(use_rows), point, col, closed=True, weight_fn=weight_fn)
    if cap_bottom:
        F.append(tuple(reversed(range(k, k + n))))
    if cap_top:
        F.append(tuple(range(len(V) - n, len(V))))


def bead(col, x, y, z, w, h, l, n=12, tilt=0.0, weights=None, glow_slot=None, is_shadow=False, jitter=True):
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
    elif is_shadow:
        shadow_f.extend(range(start, len(F)))


def thread(col, p, q, w, weights=None):
    p = Vector(p)
    q = Vector(q)
    d = (q - p).normalized()
    h = d.orthogonal().normalized()
    k = d.cross(h)
    wf = (lambda u, t, pt: weights) if weights else None
    sheet(6, 2, lambda u, t: tuple(p.lerp(q, t) + w * (h * cos(2 * pi * u) + k * sin(2 * pi * u))), col, weight_fn=wf)


# =====================================================================
# SMOOTH, VOLUME-PRESERVING WEIGHT FUNCTIONS (28-bone humanoid + cloth)
# =====================================================================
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
        if z < 0.095:
            toe_w = smoothstep(0.085, 0.155, y)
            return {ft: 1.0 - toe_w, to: toe_w}
        if z < 0.21:
            f_w = 1.0 - smoothstep(0.090, 0.205, z)
            toe_w = (1.0 - smoothstep(0.090, 0.135, z)) * smoothstep(0.095, 0.160, y) * 0.55
            return {ft: max(0.0, f_w - toe_w), to: toe_w, lo: 1.0 - f_w}
        if z < 0.42:
            return {lo: 1.0}
        if z < 0.60:
            # Wide, smooth knee blend preserves calf/thigh volume during deep crouch/run
            u_w = smoothstep(0.42, 0.60, z)
            return {lo: 1.0 - u_w, up: u_w}
        if z < 0.78:
            return {up: 1.0}
        # Wide hip blend into pelvis
        h_w = smoothstep(0.78, 0.96, z)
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
        if z < 0.845:
            return {ha: 1.0}
        if z < 0.925:
            h_w = 1.0 - smoothstep(0.845, 0.925, z)
            return {ha: h_w, la: 1.0 - h_w}
        if z < 1.04:
            return {la: 1.0}
        if z < 1.23:
            # Wide elbow blend for fluid forearm flexion without pinching
            u_w = smoothstep(1.04, 1.23, z)
            return {la: 1.0 - u_w, ua: u_w}
        if z < 1.27:
            return {ua: 1.0}
        # Gradual shoulder/deltoid transition into clavicle + chest
        s_w = smoothstep(1.27, 1.43, z)
        c_w = smoothstep(1.36, 1.45, z) * 0.35
        return {ua: max(0.0, 1.0 - s_w), sh: max(0.0, s_w - c_w), 'Chest': c_w}

    return fn


def torso_weights(u, t, p):
    x, y, z = p
    # Lower tunic skirt (z < 0.95): smoothly follows left/right UpperLeg so strides never clip!
    if z < 0.95:
        skirt_drop = smoothstep(0.95, 0.72, z)
        side_l = smoothstep(0.03, -0.14, x)
        side_r = smoothstep(-0.03, 0.14, x)
        leg_follow = 0.68 * skirt_drop
        wl = leg_follow * side_l
        wr = leg_follow * side_r
        wh = max(0.15, 1.0 - wl - wr)
        return {'Hips': wh, 'UpperLeg.L': wl, 'UpperLeg.R': wr}
    if z < 1.07:
        sp = smoothstep(0.95, 1.07, z)
        return {'Hips': 1.0 - sp, 'Spine': sp}
    if z < 1.20:
        sp1 = smoothstep(1.07, 1.20, z)
        return {'Spine': 1.0 - sp1, 'Spine1': sp1}
    if z < 1.33:
        ch = smoothstep(1.20, 1.33, z)
        return {'Spine1': 1.0 - ch, 'Chest': ch}
    if z < 1.40:
        return {'Chest': 1.0}
    nk = smoothstep(1.39, 1.47, z)
    return {'Chest': 1.0 - nk, 'Neck': nk}


def mantle_weights(u, t, p):
    x, y, z = p
    # Upper collar follows Chest/Neck smoothly
    if z > 1.43:
        nk = smoothstep(1.43, 1.52, z)
        return {'Chest': 1.0 - nk, 'Neck': nk}

    # Vertical drop factor (0 at shoulder crest z=1.43, 1 at hem z=0.80)
    drop = smoothstep(1.43, 0.92, z)
    lower_drop = smoothstep(1.16, 0.72, z)

    # Angular sector around torso (+Y front, -Y back, +-X sides)
    ang = atan2(x, y)  # 0=front, +-pi=back, +-pi/2=sides
    front_s = max(0.0, cos(ang)) ** 1.5
    back_s = max(0.0, -cos(ang)) ** 1.3
    side_l = max(0.0, -sin(ang)) ** 1.6
    side_r = max(0.0, sin(ang)) ** 1.6

    wd = {'Chest': max(0.08, 1.0 - drop * 0.92)}
    if back_s > 0.01:
        b_tot = drop * back_s * 0.95
        b2 = b_tot * lower_drop * 0.85
        b1 = b_tot - b2
        wd['MantleBack1'] = b1
        if b2 > 0.01:
            wd['MantleBack2'] = b2
    if front_s > 0.01:
        wd['MantleFront'] = drop * front_s * 0.82
    if side_l > 0.01:
        # Gentle shoulder + MantleSide.L drape so raising arms lifts cloth without sharp pinching
        arm_follow = smoothstep(1.40, 1.18, z) * (1.0 - 0.55 * lower_drop)
        wd['MantleSide.L'] = drop * side_l * 0.62
        wd['Shoulder.L'] = drop * side_l * 0.16
        wd['UpperArm.L'] = arm_follow * side_l * 0.24
    if side_r > 0.01:
        arm_follow = smoothstep(1.40, 1.18, z) * (1.0 - 0.55 * lower_drop)
        wd['MantleSide.R'] = drop * side_r * 0.62
        wd['Shoulder.R'] = drop * side_r * 0.16
        wd['UpperArm.R'] = arm_follow * side_r * 0.24
    return wd


def collar_weights(u, t, p):
    z = p[2]
    if z < 1.44:
        return {'Chest': 0.78, 'Neck': 0.22}
    if z < 1.52:
        nk = smoothstep(1.44, 1.52, z)
        return {'Chest': (1.0 - nk) * 0.70, 'Neck': 0.30 + nk * 0.55, 'Head': nk * 0.15}
    hd = smoothstep(1.52, 1.59, z)
    return {'Neck': (1.0 - hd) * 0.75, 'Head': 0.25 + hd * 0.75}


def head_weights(u, t, p):
    z = p[2]
    if z < 1.46:
        return {'Neck': 0.65, 'Chest': 0.35}
    if z < 1.54:
        hd = smoothstep(1.46, 1.54, z)
        return {'Neck': 1.0 - hd, 'Head': hd}
    return {'Head': 1.0}


# =====================================================================
# 1. LEGS, THICKER BOOTS (zero pant clipping), THINNER ARMS + WRISTBANDS
#    Resampled with dense edge loops for smooth knee/hip/elbow/shoulder bends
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
    ]], fold=0.034, n=28, weight_fn=lw, rings=36)

    # Shin wraps: placed strictly ABOVE the thick boot cuff (z = 0.295..0.435)
    for i in range(4):
        z = 0.295 + i * 0.033
        w = 0.062 + 0.007 * sin(i * 0.7)
        loft(['705748', '826951', '665043'][i % 3], [
            (z, x, -0.008, w, 0.079),
            (z + 0.040, x, -0.009, w + 0.003, 0.081),
        ], fold=0.032, n=24, weight_fn=lw, rings=4)

    # THICKER BOOTS: chunky sole, sturdy welt, wide shaft + rolled leather cuff hiding pant join
    for z, w, h, col in [(0.0, 0.082, 0.158, dark), (0.034, 0.080, 0.154, leather)]:
        loft(col, [
            (z, x, 0.060, w, h),
            (z + 0.024, x, 0.060, w, h),
            (z + 0.044, x, 0.058, w * 0.94, h * 0.96),
        ], fold=0.015, n=24, weight_fn=lw, rings=5)

    loft(leather, [
        (0.068, x,  0.058, 0.078, 0.148),
        (0.102, x,  0.048, 0.076, 0.136),
        (0.152, x,  0.006, 0.074, 0.095),
        (0.205, x, -0.004, 0.079, 0.097),
        (0.255, x, -0.006, 0.084, 0.101),
        (0.292, x, -0.006, 0.087, 0.104),
    ], fold=0.024, n=24, weight_fn=lw, rings=18)

    # Thick rolled/folded boot top cuff collar (adds real leather thickness & hides pant join)
    loft(boot_cuff, [
        (0.244, x, -0.006, 0.086, 0.103),
        (0.264, x, -0.006, 0.093, 0.110),
        (0.288, x, -0.006, 0.094, 0.111),
        (0.302, x, -0.006, 0.088, 0.105),
        (0.296, x, -0.006, 0.064, 0.076),
    ], fold=0.022, n=24, weight_fn=lw, cap_top=False, rings=9)

    # THINNER ARMS (lean, hard-lived build — generous clearance under wrist bands; dense elbow/shoulder loops)
    loft(mud, [(z, s * a, y, w, h) for z, a, y, w, h in [
        (0.865, 0.304, 0.048, 0.029, 0.033),
        (0.955, 0.298, 0.033, 0.035, 0.038),
        (1.045, 0.289, 0.017, 0.041, 0.044),
        (1.115, 0.275, 0.002, 0.044, 0.047),
        (1.145, 0.271, 0.000, 0.049, 0.052),
        (1.205, 0.257, 0.000, 0.053, 0.057),
        (1.320, 0.218, 0.000, 0.061, 0.067),
        (1.412, 0.184, 0.000, 0.055, 0.062),
    ]], fold=0.024, n=28, weight_fn=aw, rings=34)

    # Wrist bands: aligned to arm centerline with >=1 cm radial clearance outside the thinner sleeve
    for i in range(5):
        frac0 = i / 5.0
        frac1 = (i + 1) / 5.0
        z0 = 0.878 + 0.034 * i
        z1 = z0 + 0.040
        cx0 = s * (0.303 - 0.015 * frac0)
        cx1 = s * (0.303 - 0.015 * frac1)
        cy0 = 0.046 - 0.029 * frac0
        cy1 = 0.046 - 0.029 * frac1
        rw0 = 0.044 + i * 0.0036
        rh0 = 0.047 + i * 0.0036
        loft(['957b60', 'b0926d', '80634d'][i % 3], [
            (z0, cx0, cy0, rw0, rh0),
            (z1, cx1, cy1, rw0 + 0.0032, rh0 + 0.0034),
        ], fold=0.028, n=24, weight_fn=aw, rings=4)

    # Slimmer gloved hands matching thinner wrists
    bead(leather, 0.308 * s, 0.052, 0.834, 0.034, 0.047, 0.068, weights=hand_w)
    for i in range(4):
        bead(mud, 0.303 * s, 0.016 + i * 0.024, 0.782, 0.022, 0.013, 0.042 - 0.003 * abs(i - 2), weights=hand_w)
    bead(leather, 0.286 * s, 0.090, 0.820, 0.017, 0.020, 0.044, weights=hand_w)


# =====================================================================
# 2. TUNIC (dense loops + leg-blended skirt), BELT, POUCH
# =====================================================================
loft(wool, [(z, 0, 0, w, h) for z, w, h in [
    (0.702, 0.236, 0.155),
    (0.820, 0.210, 0.140),
    (0.970, 0.172, 0.120),
    (1.036, 0.167, 0.113),
    (1.076, 0.184, 0.125),
    (1.105, 0.168, 0.116),
    (1.300, 0.214, 0.135),
    (1.395, 0.228, 0.110),
    (1.460, 0.084, 0.080),
]], fold=0.056, n=64, weight_fn=torso_weights, rings=38)

loft(leather, [(0.970, 0, 0, 0.190, 0.136), (1.046, 0, 0, 0.184, 0.132)], fold=0.025, n=48, weight_fn=torso_weights, rings=6)
belt_w = {'Hips': 0.5, 'Spine': 0.5}
for z in (0.977, 1.040):
    thread('95704f', (-0.043, 0.141, z), (0.043, 0.141, z), 0.006, weights=belt_w)
for bx in (-0.043, 0.043):
    thread('95704f', (bx, 0.141, 0.977), (bx, 0.141, 1.040), 0.006, weights=belt_w)
pouch_w = {'Hips': 0.72, 'Spine': 0.28}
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
    w = 0.104 + 0.214 * min(1.0, t * 4.0) ** 0.62 + 0.056 * t + pleat
    h = 0.106 + 0.063 * min(1.0, t * 4.0) + 0.098 * t + pleat
    return w * x, -h * f - 0.052 * t * t, 1.505 + (z - 1.505) * t ** 1.46 + 0.011 * sin(8 * a + t * 4)


sheet(144, 36, lambda u, t: mantle(u, 1.0 - t), rust, weight_fn=mantle_weights)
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

# Layered neck cowl / collar folds (smoothly weighted across Chest -> Neck -> Head)
for i in range(4):
    z = 1.408 + 0.033 * i
    w = 0.210 - 0.021 * i
    loft(['6d2c20', '923a26', 'b45131', '843522'][i], [
        (z, 0, 0.012, w, 0.170),
        (z + 0.020, 0, 0.012, w + 0.007, 0.178),
        (z + 0.044, 0, 0.012, w - 0.009, 0.162),
    ], fold=0.046, n=64, weight_fn=collar_weights, rings=5)


# =====================================================================
# 4. REALISTIC ADULT-PROPORTIONED HEAD + TAILORED DEEP-SHADOW HOOD + EYES
#    - Full adult head: chin z=1.525 -> crown z=1.760 (23.5 cm tall, 16.4 cm wide)
#    - Tailored draped hood fits the real head (no balloon proportions) with
#      strong forward brow overhang + matte pitch-black shadow interior
#    - Face is full-sized but deeply obscured by hood shadow; glowing eyes pierce void
# =====================================================================
HOOD_PROFILE = [
    # (y, w, h, z, is_inner) — tailored cowl wrapping a 16.4 x 23.5 cm adult skull
    (-0.178, 0.018, 0.026, 1.625, False),  # draped pointed rear tail
    (-0.132, 0.088, 0.106, 1.648, False),  # rear taper
    (-0.056, 0.122, 0.138, 1.656, False),  # rear cranium
    ( 0.024, 0.128, 0.144, 1.658, False),  # crown crest (top ~1.802)
    ( 0.108, 0.124, 0.138, 1.652, False),  # front cowl drape
    ( 0.178, 0.114, 0.126, 1.640, False),  # deep overhanging cowl rim
    ( 0.170, 0.102, 0.114, 1.638, True),   # rolled inner lip
    ( 0.112, 0.098, 0.116, 1.640, True),   # inner shadow tunnel
    ( 0.015, 0.102, 0.122, 1.644, True),   # deep back lining
]


def hood_pt(u, t):
    a = 2 * pi * u
    idx = round(t * (len(HOOD_PROFILE) - 1))
    y, w, h, z, _ = HOOD_PROFILE[idx]
    q = 1.0 + 0.044 * sin(7 * a + t * 3) + 0.032 * sin(4 * a - t * 3)
    # Brow overhang: top front (cos(a) > 0) projects strongly forward and dips low over eyes
    brow = max(0.0, cos(a))
    # Subtle medieval peak at top center of cowl
    peak = 0.014 * (brow ** 3.0) * smoothstep(0.18, 0.58, t) * (1.0 - smoothstep(0.68, 0.90, t))
    rim_factor = smoothstep(0.32, 0.64, t) * (1.0 - 0.55 * smoothstep(0.75, 1.0, t))
    y_over = 0.036 * (brow ** 1.2) * rim_factor
    z_dip = -0.022 * (brow ** 1.5) * rim_factor
    # Lower sides curve slightly inward toward the jaw/collar for natural wool drape
    cheek_drape = -0.008 * max(0.0, -cos(a)) * rim_factor
    return (w + cheek_drape) * sin(a) * q, y + y_over + 0.006 * sin(3 * a), z + z_dip + peak + h * cos(a) * q


def hood_color(u, t, p):
    # Outer rust cloth transitions sharply at the rolled rim into pitch-black shadow cavity
    if t < 0.58:
        return rust
    if t < 0.68:
        # Darkened rolled shadow rim
        return (0.20, 0.08, 0.06)
    # Pitch-black interior shadow cavity
    return (0.012, 0.009, 0.012)


sheet(
    64,
    len(HOOD_PROFILE),
    hood_pt,
    rust,
    closed=True,
    weight_fn=head_weights,
    color_fn=hood_color,
    face_tag_fn=lambda u, t: t >= 0.65,
)

# Subtle worn overcast stitching along the outer hood rim (index 5 of 8)
rim_t = 5.0 / (len(HOOD_PROFILE) - 1)
for i in range(64):
    p0 = hood_pt(i / 64.0, rim_t)
    p1 = hood_pt((i + 0.62) / 64.0, rim_t)
    thread(edge, p0, p1, 0.0018, weights={'Head': 1.0})


# FULL-SIZED REALISTIC ADULT HEAD & LEAN FACE (23.5 cm chin-to-crown, 16.4 cm wide)
# Deeply hidden inside the pitch-black hood shadow — full proportions, strong shadow!
def face_point(u, t):
    # u in [0, 1) -> azimuth around head, phi=0 is FRONT (+Y)
    # Negative phi ensures outward-facing CCW normals: (-X) x (+Z) = +Y
    phi = -(u - 0.5) * 2.0 * pi
    s_phi = sin(phi)
    c_phi = cos(phi)
    front = max(0.0, c_phi)

    # Vertical landmarks: neck base z=1.455 -> chin z=1.525 -> mouth 1.565 -> nose 1.605 -> eyes 1.638 -> crown 1.760
    z = 1.455 + t * 0.305
    if t < 0.23:
        # Realistic adult neck rising into jaw
        nt = t / 0.23
        rx = 0.056 + 0.009 * nt
        ry = 0.060 + 0.011 * nt
        y_off = 0.008 + 0.012 * nt
    else:
        # Full realistic adult cranium + lean angular jaw
        ht = (t - 0.23) / 0.77  # 0 at chin (1.525), 1 at crown (1.760)
        v = (ht - 0.5) * pi
        jaw_taper = 0.74 + 0.26 * smoothstep(0.04, 0.54, ht)
        rx = 0.082 * cos(v) * jaw_taper
        ry = 0.102 * cos(v) * (0.86 + 0.14 * smoothstep(0.0, 0.48, ht))
        y_off = 0.022

    # Anatomical facial relief (front hemisphere only)
    relief = 0.0
    if front > 0.05:
        # 1. Prominent lean brow ridge (t ~ 0.68, z ~ 1.662)
        brow_g = exp(-((t - 0.68) / 0.052) ** 2) * exp(-(phi / 0.55) ** 2)
        relief += 0.013 * brow_g

        # 2. Deeply recessed orbital sockets (t ~ 0.60, z ~ 1.638, phi ~ +-0.31)
        for sign in (-1.0, 1.0):
            eye_g = exp(-((t - 0.60) / 0.048) ** 2) * exp(-((phi - sign * 0.31) / 0.18) ** 2)
            relief -= 0.018 * eye_g

        # 3. Narrow aquiline nose bridge + tip (t ~ 0.49..0.63)
        nose_bridge = exp(-((t - 0.558) / 0.068) ** 2) * exp(-(phi / 0.105) ** 2)
        nose_tip = exp(-((t - 0.492) / 0.036) ** 2) * exp(-(phi / 0.125) ** 2)
        relief += 0.021 * nose_bridge + 0.020 * nose_tip
        for sign in (-1.0, 1.0):
            ala = exp(-((t - 0.482) / 0.024) ** 2) * exp(-((phi - sign * 0.15) / 0.08) ** 2)
            relief += 0.006 * ala

        # 4. High gaunt cheekbones + hollow cheeks
        for sign in (-1.0, 1.0):
            cheek_bone = exp(-((t - 0.515) / 0.055) ** 2) * exp(-((phi - sign * 0.45) / 0.20) ** 2)
            relief += 0.011 * cheek_bone
            hollow = exp(-((t - 0.380) / 0.068) ** 2) * exp(-((phi - sign * 0.41) / 0.21) ** 2)
            relief -= 0.013 * hollow

        # 5. Thin set lips + mouth crease (t ~ 0.365)
        upper_lip = exp(-((t - 0.384) / 0.017) ** 2) * exp(-(phi / 0.21) ** 2)
        mouth_line = exp(-((t - 0.365) / 0.010) ** 2) * exp(-(phi / 0.23) ** 2)
        lower_lip = exp(-((t - 0.347) / 0.017) ** 2) * exp(-(phi / 0.19) ** 2)
        relief += 0.007 * upper_lip - 0.006 * mouth_line + 0.0065 * lower_lip

        # 6. Lean angular adult chin & jawline (t ~ 0.265)
        chin = exp(-((t - 0.265) / 0.044) ** 2) * exp(-(phi / 0.24) ** 2)
        relief += 0.014 * chin

    x = rx * s_phi
    y = y_off + (ry + relief) * c_phi
    return (x, y, z)


def face_color(u, t, p):
    # STRONG HOOD SHADOW: upper 70% of the full-sized face is swallowed in pitch-black
    # cowl darkness; only the faintest, heavily-shadowed silhouette of lower nose tip,
    # lips, and angular chin barely emerges at the very bottom front opening.
    phi = -(u - 0.5) * 2.0 * pi
    front = max(0.0, cos(phi))

    # Curtain of pitch-black shadow drops low past the eyes and cheekbones (t > 0.46 = black)
    lit_z = 1.0 - smoothstep(0.32, 0.49, t)
    lit_front = smoothstep(0.45, 0.94, front)
    neck_dark = 1.0 - smoothstep(0.16, 0.26, t)

    # Extra shadow in sockets, mouth crease, under nose, cheek hollows
    mouth_dark = 0.70 * exp(-((t - 0.365) / 0.014) ** 2) * exp(-(phi / 0.24) ** 2)
    under_nose = 0.65 * exp(-((t - 0.448) / 0.024) ** 2) * exp(-(phi / 0.16) ** 2)

    # Faint grazing rim on nose tip & chin only — never bright!
    nose_catch = 0.18 * exp(-((t - 0.485) / 0.032) ** 2) * exp(-(phi / 0.11) ** 2)
    chin_catch = 0.24 * exp(-((t - 0.265) / 0.045) ** 2) * exp(-(phi / 0.22) ** 2)

    vis = lit_z * lit_front * (1.0 - 0.85 * neck_dark)
    vis = max(0.0, min(0.42, vis * 0.42 + nose_catch + chin_catch - mouth_dark - under_nose))

    # Pitch-black cowl void -> muted shadow-veiled ash skin
    sh_r, sh_g, sh_b = 0.008, 0.006, 0.009
    sk_r, sk_g, sk_b = 0.46, 0.37, 0.32
    return (
        sh_r + (sk_r - sh_r) * vis,
        sh_g + (sk_g - sh_g) * vis,
        sh_b + (sk_b - sh_b) * vis,
    )


# Entire head/face uses matte 'Hood shadow' material (zero specular so lights never create helmet glare!)
sheet(
    48,
    36,
    face_point,
    dark,
    closed=True,
    weight_fn=head_weights,
    color_fn=face_color,
    jitter=False,
    face_tag_fn=lambda u, t: True,
)

# Glowing pale multicolored Rylmwalker eyes at realistic adult spacing (x = +-0.0315, 6.3 cm IPD)
for s, col, slot in ((-1, '6bece4', 'L'), (1, 'f5b572', 'R')):
    # Pitch-black socket shroud + narrow intense glowing eye piercing out of hood void
    bead('040304', 0.0315 * s, 0.106, 1.638, 0.019, 0.009, 0.010, n=16, tilt=0.14 * s, weights={'Head': 1.0}, is_shadow=True, jitter=False)
    bead(col, 0.0315 * s, 0.114, 1.638, 0.0130, 0.0046, 0.0046, n=16, tilt=0.14 * s, weights={'Head': 1.0}, glow_slot=slot, jitter=False)


# =====================================================================
# 5. BUILD MESH + 28-BONE HUMANOID & CLOTH ARMATURE (Skeleton3D) + EXPORT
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

# Materials:
# 0: Worn cloth (vertex colors, roughness 0.89)
# 1: Rylm eye cyan (emissive)
# 2: Rylm eye gold (emissive)
# 3: Hood shadow (vertex colors, roughness 1.0, zero specular -> true pitch-black cowl void)
MAT_SPECS = [
    ('Worn cloth',     0.89, 0.25, None,                    0.0),
    ('Rylm eye cyan',  0.22, 0.50, (0.14, 0.92, 0.96, 1.0), 0.95),
    ('Rylm eye gold',  0.22, 0.50, (0.98, 0.62, 0.18, 1.0), 0.95),
    ('Hood shadow',    1.00, 0.00, None,                    0.0),
]
for name, rough, spec, emis_col, emis_str in MAT_SPECS:
    mat = b.data.materials.new(name)
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    links = mat.node_tree.links
    shader = nodes.get('Principled BSDF')
    shader.inputs['Roughness'].default_value = rough
    if 'Specular IOR Level' in shader.inputs:
        shader.inputs['Specular IOR Level'].default_value = spec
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
for idx in shadow_f:
    mesh.polygons[idx].material_index = 3
for idx in glow_l:
    mesh.polygons[idx].material_index = 1
for idx in glow_r:
    mesh.polygons[idx].material_index = 2

# --- Armature (28-bone humanoid + 5 cloth bones Skeleton3D) ---
arm_data = b.data.armatures.new('Skeleton')
arm_obj = b.data.objects.new('Armature', arm_data)
b.context.collection.objects.link(arm_obj)

b.context.view_layer.objects.active = arm_obj
b.ops.object.mode_set(mode='EDIT')

# (name, parent, head, tail, roll_target_vec)
# Aligning roll toward +Y (forward) guarantees clean anatomical X-axis flexion in Godot!
FWD = Vector((0.0, 1.0, 0.0))
UP = Vector((0.0, 0.0, 1.0))

BONES = [
    ('Root',        None,          ( 0.000,  0.000, 0.000), ( 0.000,  0.000, 0.140), FWD),
    ('Hips',        'Root',        ( 0.000,  0.000, 0.940), ( 0.000,  0.000, 1.030), FWD),
    ('Spine',       'Hips',        ( 0.000,  0.000, 1.030), ( 0.000,  0.000, 1.150), FWD),
    ('Spine1',      'Spine',       ( 0.000,  0.000, 1.150), ( 0.000,  0.000, 1.280), FWD),
    ('Chest',       'Spine1',      ( 0.000,  0.000, 1.280), ( 0.000,  0.000, 1.430), FWD),
    ('Neck',        'Chest',       ( 0.000,  0.000, 1.430), ( 0.000,  0.010, 1.525), FWD),
    ('Head',        'Neck',        ( 0.000,  0.010, 1.525), ( 0.000,  0.020, 1.760), FWD),

    # 5 secondary cloth bones for organic mantle flow & billowing
    ('MantleBack1', 'Chest',       ( 0.000, -0.105, 1.380), ( 0.000, -0.155, 1.080), FWD),
    ('MantleBack2', 'MantleBack1', ( 0.000, -0.155, 1.080), ( 0.000, -0.195, 0.720), FWD),
    ('MantleSide.L','Chest',       (-0.185, -0.020, 1.340), (-0.265, -0.045, 0.940), FWD),
    ('MantleSide.R','Chest',       ( 0.185, -0.020, 1.340), ( 0.265, -0.045, 0.940), FWD),
    ('MantleFront', 'Chest',       ( 0.000,  0.110, 1.380), ( 0.000,  0.155, 1.020), FWD),

    # Left arm (-X when facing +Y)
    ('Shoulder.L',  'Chest',       (-0.055,  0.000, 1.375), (-0.184,  0.000, 1.398), FWD),
    ('UpperArm.L',  'Shoulder.L',  (-0.184,  0.000, 1.398), (-0.271,  0.000, 1.135), FWD),
    ('LowerArm.L',  'UpperArm.L',  (-0.271,  0.000, 1.135), (-0.304,  0.048, 0.865), FWD),
    ('Hand.L',      'LowerArm.L',  (-0.304,  0.048, 0.865), (-0.306,  0.053, 0.765), FWD),

    # Right arm (+X when facing +Y)
    ('Shoulder.R',  'Chest',       ( 0.055,  0.000, 1.375), ( 0.184,  0.000, 1.398), FWD),
    ('UpperArm.R',  'Shoulder.R',  ( 0.184,  0.000, 1.398), ( 0.271,  0.000, 1.135), FWD),
    ('LowerArm.R',  'UpperArm.R',  ( 0.271,  0.000, 1.135), ( 0.304,  0.048, 0.865), FWD),
    ('Hand.R',      'LowerArm.R',  ( 0.304,  0.048, 0.865), ( 0.306,  0.053, 0.765), FWD),

    # Left leg
    ('UpperLeg.L',  'Hips',        (-0.100,  0.000, 0.920), (-0.119,  0.015, 0.510), FWD),
    ('LowerLeg.L',  'UpperLeg.L',  (-0.119,  0.015, 0.510), (-0.116,  0.000, 0.140), FWD),
    ('Foot.L',      'LowerLeg.L',  (-0.116,  0.000, 0.140), (-0.116,  0.120, 0.040), UP),
    ('Toes.L',      'Foot.L',      (-0.116,  0.120, 0.040), (-0.116,  0.200, 0.030), UP),

    # Right leg
    ('UpperLeg.R',  'Hips',        ( 0.100,  0.000, 0.920), ( 0.119,  0.015, 0.510), FWD),
    ('LowerLeg.R',  'UpperLeg.R',  ( 0.119,  0.015, 0.510), ( 0.116,  0.000, 0.140), FWD),
    ('Foot.R',      'LowerLeg.R',  ( 0.116,  0.000, 0.140), ( 0.116,  0.120, 0.040), UP),
    ('Toes.R',      'Foot.R',      ( 0.116,  0.120, 0.040), ( 0.116,  0.200, 0.030), UP),
]

ebones = {}
for bname, parent_name, head, tail, roll_vec in BONES:
    eb = arm_data.edit_bones.new(bname)
    eb.head = Vector(head)
    eb.tail = Vector(tail)
    eb.align_roll(roll_vec)
    if parent_name:
        eb.parent = ebones[parent_name]
    ebones[bname] = eb

b.ops.object.mode_set(mode='OBJECT')

# Parent mesh to armature + attach Armature modifier
obj.parent = arm_obj
mod = obj.modifiers.new(name='Armature', type='ARMATURE')
mod.object = arm_obj

# Create vertex groups and assign exact normalized weights
vgroups = {bname: obj.vertex_groups.new(name=bname) for bname, _, _, _, _ in BONES}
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
