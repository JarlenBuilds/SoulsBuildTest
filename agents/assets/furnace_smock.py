"""blender -b -t 2 -P agents/assets/furnace_smock.py
Rigged Furnace Smock (The Apprentice starting class, Concept C approved by Jarlen),
metres, +Y front (+Z up).
Exports Godot 4.8-ready GLB with 28-bone humanoid + smock Armature (Skeleton3D),
vertex colors, and distinct PBR materials (quilted canvas, oilcloth, boiled leather,
forged iron, hood lining, shadow skin, and emissive Rylmwalker eyes).
"""
import sys
import bpy as b
import random
from math import sin, cos, pi, exp, atan2
from pathlib import Path
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
from hood_mist_lib import build_hood_mist_and_halos

b.ops.wm.read_factory_settings(use_empty=True)
r = random.Random(83)

V = []          # vertex positions
F = []          # face index tuples
C = []          # linear RGBA vertex colors
W = []          # per-vertex dict[bone_name, weight]
MAT_IDX = []    # per-face material index (0..7)

# Material slot constants
MAT_CLOTH   = 0  # Oil-darkened quilted canvas/linen smock & trousers (matte)
MAT_LEATHER = 1  # Boiled leather yoke, bracers, belt, half-chaps, boots (semi-sheen)
MAT_IRON    = 2  # Forged iron rivets, twin buckles, utility rings, toe caps (metallic)
MAT_OILCL   = 3  # Peaked oilcloth outer hood (waxy/oiled sheen)
MAT_LINING  = 4  # Soft matte inner hood tunnel (deep 3D shadow cavity)
MAT_SKIN    = 5  # Natural matte skin in deep hood shadow
MAT_EYE_L   = 6  # Emissive cyan-teal Rylmwalker left eye
MAT_EYE_R   = 7  # Emissive golden-amber Rylmwalker right eye

# Concept C (Furnace Smock) approved palette
SMOCK_MID  = '464c3e'
SMOCK_DK   = '282c25'
SMOCK_LIT  = '606553'
HOOD_BASE  = '333931'
HOOD_RIM   = '7a7e6c'
YOKE_MID   = '4f3628'
YOKE_DK    = '2d1e17'
YOKE_LIT   = '6e4c38'
BELT_COL   = '452c1f'
TROUSER    = '38332f'
BOOT_COL   = '3b2920'
BOOT_SOLE  = '1b1615'
GLOVE_COL  = '443025'
IRON_COL   = '8c929c'
IRON_DK    = '555a62'
DARK       = '1a1516'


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


def add_face(verts, mat_idx=MAT_CLOTH):
    F.append(verts)
    MAT_IDX.append(mat_idx)


def sheet(
    n,
    m,
    point,
    col,
    closed=True,
    weight_fn=None,
    color_fn=None,
    jitter=True,
    mat_idx=MAT_CLOTH,
    mat_fn=None,
):
    base = len(V)
    for j in range(m):
        t = j / (m - 1) if m > 1 else 0.0
        for i in range(n):
            u = i / (n if closed else max(1, n - 1))
            p = point(u, t)
            c = color_fn(u, t, p) if color_fn else col
            jv = r.uniform(0.90, 1.08) if jitter else 1.0
            wt = weight_fn(u, t, p) if weight_fn else {'Spine': 1.0}
            vertex(p, c, jv, wt)
            if j and (i or closed):
                a = base + j * n + i
                d = base + j * n + (i - 1) % n
                mi = mat_fn(u, t) if mat_fn else mat_idx
                add_face((d - n, a - n, a, d), mi)


def loft(
    col,
    rows,
    fold=0.0,
    n=24,
    weight_fn=None,
    color_fn=None,
    cap_bottom=True,
    cap_top=True,
    rings=0,
    mat_idx=MAT_CLOTH,
    jitter=True,
):
    use_rows = resample_rows(rows, rings) if rings > len(rows) else list(rows)

    def point(u, t):
        idx = round(t * (len(use_rows) - 1))
        z, x, y, w, h = use_rows[idx]
        a = 2 * pi * u
        q = 1.0 + fold * (sin(9 * a + 3 * t) + 0.55 * sin(6 * a - 4 * t) + 0.36 * cos(15 * a + t))
        return x + w * sin(a) * q, y - h * cos(a) * q, z + fold * 0.06 * sin(4 * a + t * 7)

    k = len(V)
    sheet(
        n,
        len(use_rows),
        point,
        col,
        closed=True,
        weight_fn=weight_fn,
        color_fn=color_fn,
        jitter=jitter,
        mat_idx=mat_idx,
    )
    if cap_bottom:
        add_face(tuple(reversed(range(k, k + n))), mat_idx)
    if cap_top:
        add_face(tuple(range(len(V) - n, len(V))), mat_idx)


def bead(col, x, y, z, w, h, l, n=12, tilt=0.0, weights=None, mat_idx=MAT_CLOTH, jitter=True):
    def point(u, t):
        a = u * 2 * pi
        v = (t - 0.5) * 3.13
        dx = w * sin(a) * cos(v)
        return x + dx, y - h * cos(a) * cos(v), z + l * sin(v) + dx * tilt

    wf = (lambda u, t, p: weights) if weights else None
    sheet(n, 9, point, col, closed=True, weight_fn=wf, jitter=jitter, mat_idx=mat_idx)


def rivet(x, y, z, radius=0.0068, weights=None):
    # Forged iron dome rivet with dark seated leather washer base
    bead(YOKE_DK, x, y, z, radius * 1.28, radius * 1.28, radius * 0.52, n=10, weights=weights, mat_idx=MAT_LEATHER, jitter=False)
    bead(IRON_COL, x, y, z, radius, radius, radius * 0.92, n=10, weights=weights, mat_idx=MAT_IRON, jitter=False)


def thread(col, p, q, w, weights=None, mat_idx=MAT_CLOTH):
    p = Vector(p)
    q = Vector(q)
    d = (q - p).normalized()
    h = d.orthogonal().normalized()
    k = d.cross(h)
    wf = (lambda u, t, pt: weights) if weights else None
    sheet(
        6,
        2,
        lambda u, t: tuple(p.lerp(q, t) + w * (h * cos(2 * pi * u) + k * sin(2 * pi * u))),
        col,
        weight_fn=wf,
        mat_idx=mat_idx,
        jitter=False,
    )


def torus_ring(center, normal, major_r, minor_r, col=IRON_COL, n_maj=20, n_min=8, weights=None, mat_idx=MAT_IRON):
    """3D forged iron ring hanging on belt/hip."""
    c = Vector(center)
    nrm = Vector(normal).normalized()
    ax1 = nrm.orthogonal().normalized()
    ax2 = nrm.cross(ax1).normalized()

    def point(u, t):
        a = u * 2 * pi
        b_ang = t * 2 * pi
        rad_dir = ax1 * cos(a) + ax2 * sin(a)
        pt = c + rad_dir * (major_r + minor_r * cos(b_ang)) + nrm * (minor_r * sin(b_ang))
        return tuple(pt)

    wf = (lambda u, t, p: weights) if weights else None
    sheet(n_maj, n_min + 1, point, col, closed=True, weight_fn=wf, jitter=False, mat_idx=mat_idx)


# =====================================================================
# SMOOTH, VOLUME-PRESERVING WEIGHT FUNCTIONS (28-bone humanoid + smock)
# Core 23 humanoid bones match rust_mantle.glb for shared animations!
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
            u_w = smoothstep(0.42, 0.60, z)
            return {lo: 1.0 - u_w, up: u_w}
        if z < 0.78:
            return {up: 1.0}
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
            u_w = smoothstep(1.04, 1.23, z)
            return {la: 1.0 - u_w, ua: u_w}
        if z < 1.27:
            return {ua: 1.0}
        s_w = smoothstep(1.27, 1.43, z)
        c_w = smoothstep(1.36, 1.45, z) * 0.35
        return {ua: max(0.0, 1.0 - s_w), sh: max(0.0, s_w - c_w), 'Chest': c_w}

    return fn


def smock_weights(u, t, p):
    """Smooth torso + knee-length smock skirt weights (leg-following + secondary skirt bones)."""
    x, y, z = p
    if z < 0.96:
        skirt_drop = smoothstep(0.96, 0.58, z)
        lower_drop = smoothstep(0.80, 0.56, z)
        side_l = smoothstep(0.02, -0.14, x)
        side_r = smoothstep(-0.02, 0.14, x)
        back_s = smoothstep(0.04, -0.12, y)
        front_s = smoothstep(-0.04, 0.12, y)

        # Blend hips + thigh-following + secondary smock bones for clean deep crouch & sprint
        wl = 0.52 * skirt_drop * side_l
        wr = 0.52 * skirt_drop * side_r
        wb2 = 0.34 * lower_drop * back_s
        wb1 = 0.24 * skirt_drop * back_s * (1.0 - 0.5 * lower_drop)
        wf = 0.22 * skirt_drop * front_s * (1.0 - 0.45 * (side_l + side_r))
        wh = max(0.14, 1.0 - wl - wr - wb1 - wb2 - wf)
        wd = {'Hips': wh}
        if wl > 0.01:
            wd['UpperLeg.L'] = wl
        if wr > 0.01:
            wd['UpperLeg.R'] = wr
        if wb1 > 0.01:
            wd['SmockBack1'] = wb1
        if wb2 > 0.01:
            wd['SmockBack2'] = wb2
        if wf > 0.01:
            wd['SmockFront'] = wf
        return wd
    if z < 1.07:
        sp = smoothstep(0.96, 1.07, z)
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


def yoke_weights(u, t, p):
    """Stiff boiled-leather shoulder yoke: tracks Chest/Neck with gentle shoulder lift at outer caps."""
    x, y, z = p
    abs_x = abs(x)
    tag = 'L' if x < 0 else 'R'
    sh_follow = smoothstep(0.14, 0.255, abs_x)
    ua_follow = smoothstep(0.20, 0.285, abs_x) * smoothstep(1.42, 1.29, z) * 0.42
    nk_follow = smoothstep(1.41, 1.49, z) * (1.0 - sh_follow)
    ch_w = max(0.10, 1.0 - sh_follow * 0.55 - ua_follow - nk_follow * 0.55)
    wd = {'Chest': ch_w}
    if sh_follow > 0.01:
        wd[f'Shoulder.{tag}'] = sh_follow * 0.55
    if ua_follow > 0.01:
        wd[f'UpperArm.{tag}'] = ua_follow
    if nk_follow > 0.01:
        wd['Neck'] = nk_follow * 0.55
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
# 1. LEGS, BUCKLED HALF-CHAPS, CLOUTED FORGE BOOTS, QUILTED SLEEVES + BRACERS
# =====================================================================
for s in (-1, 1):
    x = s * 0.118
    lw = leg_weights(s)
    aw = arm_weights(s)
    hand_w = {f'Hand.{side_tag(s)}': 1.0}
    lo_leg_w = {f'LowerLeg.{side_tag(s)}': 1.0}

    # Sturdy charcoal-brown work trousers (tapered cleanly inside half-chaps & boot shaft)
    loft(TROUSER, [(z, s * a, y, w, h) for z, a, y, w, h in [
        (0.24, 0.118, -0.004, 0.048, 0.054),
        (0.32, 0.119, -0.007, 0.056, 0.064),
        (0.42, 0.121, -0.010, 0.066, 0.074),
        (0.49, 0.121,  0.015, 0.068, 0.076),
        (0.52, 0.120,  0.017, 0.078, 0.085),
        (0.56, 0.120,  0.014, 0.076, 0.082),
        (0.64, 0.115,  0.006, 0.086, 0.094),
        (0.79, 0.096,  0.000, 0.098, 0.106),
        (0.95, 0.080,  0.000, 0.095, 0.106),
    ]], fold=0.026, n=28, weight_fn=lw, rings=36, mat_idx=MAT_CLOTH)

    # HEAVY BUCKLED BOILED-LEATHER HALF-CHAPS / FORGE GAITERS (z = 0.23..0.50, >=1 cm clearance over trousers)
    def chap_color(u, t, p):
        # Slightly darker near seams & bottom, lighter worn ridge on front shin
        a = 2 * pi * u
        shin = max(0.0, -cos(a))
        wear = 0.85 + 0.22 * shin * smoothstep(0.15, 0.85, t)
        return (0.29 * wear, 0.20 * wear, 0.15 * wear)

    loft(YOKE_MID, [
        (0.235, x, -0.005, 0.083, 0.098),
        (0.290, x, -0.007, 0.081, 0.095),
        (0.360, x, -0.009, 0.084, 0.098),
        (0.435, x, -0.003, 0.086, 0.099),
        (0.488, x,  0.012, 0.085, 0.097),
        (0.500, x,  0.014, 0.079, 0.090),
    ], fold=0.018, n=28, weight_fn=lw, color_fn=chap_color, cap_top=False, rings=18, mat_idx=MAT_LEATHER)

    # Three buckled leather straps + iron buckles/rivets on each half-chap (z = 0.29, 0.37, 0.45)
    for sz in (0.295, 0.372, 0.448):
        cy = -0.008 if sz < 0.42 else 0.004
        loft(YOKE_DK, [
            (sz - 0.011, x, cy, 0.089, 0.103),
            (sz + 0.011, x, cy, 0.089, 0.103),
        ], fold=0.010, n=24, weight_fn=lw, rings=3, mat_idx=MAT_LEATHER)
        # Forged iron side buckle on outer face (+s * X)
        bx = x + s * 0.091
        for bz in (sz - 0.012, sz + 0.012):
            thread(IRON_COL, (bx, cy - 0.014, bz), (bx, cy + 0.014, bz), 0.0038, weights=lo_leg_w, mat_idx=MAT_IRON)
        for by in (cy - 0.014, cy + 0.014):
            thread(IRON_COL, (bx, by, sz - 0.012), (bx, by, sz + 0.012), 0.0038, weights=lo_leg_w, mat_idx=MAT_IRON)
        rivet(x + s * 0.084, cy + 0.032, sz, radius=0.0055, weights=lo_leg_w)

    # HEAVY CLOUTED FORGE WORK BOOTS (thick sole, reinforced leather upper, iron toe-cap band)
    for z, w, h, col in [(0.0, 0.086, 0.162, BOOT_SOLE), (0.036, 0.083, 0.157, BOOT_COL)]:
        loft(col, [
            (z, x, 0.062, w, h),
            (z + 0.024, x, 0.062, w, h),
            (z + 0.044, x, 0.060, w * 0.94, h * 0.96),
        ], fold=0.012, n=24, weight_fn=lw, rings=5, mat_idx=MAT_LEATHER)

    loft(BOOT_COL, [
        (0.068, x,  0.060, 0.080, 0.150),
        (0.104, x,  0.050, 0.078, 0.138),
        (0.156, x,  0.008, 0.078, 0.098),
        (0.212, x, -0.004, 0.085, 0.102),
        (0.262, x, -0.005, 0.088, 0.104),
    ], fold=0.018, n=24, weight_fn=lw, rings=16, mat_idx=MAT_LEATHER)

    # Forged iron toe-cap plate on front of each forge boot
    bead(IRON_DK, x, 0.174, 0.062, 0.066, 0.048, 0.036, n=16, weights={f'Toes.{side_tag(s)}': 0.7, f'Foot.{side_tag(s)}': 0.3}, mat_idx=MAT_IRON, jitter=False)

    # PADDED QUILTED SMOCK SLEEVES (slightly sturdier blacksmith arms, clear under leather bracers)
    def sleeve_color(u, t, p):
        # Horizontal quilted seam shading along upper sleeve
        q_band = sin(t * pi * 7.0)
        shade = 0.88 + 0.14 * q_band
        return (0.275 * shade, 0.298 * shade, 0.242 * shade)

    loft(SMOCK_MID, [(z, s * a, y, w, h) for z, a, y, w, h in [
        (0.868, 0.308, 0.048, 0.031, 0.035),
        (0.955, 0.302, 0.033, 0.037, 0.040),
        (1.045, 0.293, 0.017, 0.048, 0.052),
        (1.115, 0.279, 0.002, 0.057, 0.060),
        (1.150, 0.274, 0.000, 0.064, 0.068),
        (1.215, 0.260, 0.000, 0.068, 0.072),
        (1.325, 0.222, 0.000, 0.074, 0.079),
        (1.412, 0.186, 0.000, 0.062, 0.068),
    ]], fold=0.022, n=28, weight_fn=aw, color_fn=sleeve_color, rings=34, mat_idx=MAT_CLOTH)

    # HEAVY BOILED-LEATHER FOREARM BRACERS / HEAT GUARDS (>=1.1 cm radial clearance over inner sleeve!)
    def bracer_color(u, t, p):
        # Weathered leather edge wear + subtle horizontal forge-crease bands
        edge_hi = 0.14 * (smoothstep(0.75, 0.98, t) + (1.0 - smoothstep(0.02, 0.20, t)))
        crease = 0.06 * sin(t * pi * 6.0)
        v = max(0.45, min(1.08, 0.82 + edge_hi + crease))
        return (0.34 * v, 0.22 * v, 0.16 * v)

    loft(YOKE_MID, [(z, s * a, y, w, h) for z, a, y, w, h in [
        (0.874, 0.307, 0.046, 0.047, 0.050),
        (0.925, 0.304, 0.038, 0.051, 0.054),
        (0.985, 0.299, 0.027, 0.055, 0.058),
        (1.048, 0.292, 0.016, 0.060, 0.063),
        (1.066, 0.290, 0.013, 0.063, 0.066),
    ]], fold=0.018, n=24, weight_fn=aw, color_fn=bracer_color, rings=16, mat_idx=MAT_LEATHER)

    # Raised dark leather top rim + 2 forged iron rivets on outer bracer face
    loft(YOKE_DK, [
        (1.052, s * 0.292, 0.016, 0.064, 0.067),
        (1.070, s * 0.290, 0.013, 0.065, 0.068),
    ], fold=0.010, n=24, weight_fn=aw, rings=3, mat_idx=MAT_LEATHER)
    la_w = {f'LowerArm.{side_tag(s)}': 1.0}
    rivet(s * 0.355, 0.036, 0.925, radius=0.0064, weights=la_w)
    rivet(s * 0.355, 0.023, 1.010, radius=0.0064, weights=la_w)

    # Rugged leather forge-gloved hands
    bead(GLOVE_COL, 0.311 * s, 0.052, 0.834, 0.037, 0.050, 0.070, weights=hand_w, mat_idx=MAT_LEATHER)
    for i in range(4):
        bead(YOKE_DK, 0.306 * s, 0.015 + i * 0.025, 0.781, 0.023, 0.014, 0.043 - 0.003 * abs(i - 2), weights=hand_w, mat_idx=MAT_LEATHER)
    bead(GLOVE_COL, 0.288 * s, 0.092, 0.820, 0.018, 0.021, 0.045, weights=hand_w, mat_idx=MAT_LEATHER)


# =====================================================================
# 2. KNEE-LENGTH OIL-DARKENED QUILTED FORGE SMOCK (with front walking slit)
# =====================================================================
SMOCK_CTRL = [
    # (z, w, h) — sturdier +2 HP silhouette, flares gently to true knee-length hem (z=0.535)
    (0.535, 0.284, 0.198),  # knee-level scorched hem
    (0.650, 0.262, 0.180),  # lower thigh
    (0.790, 0.236, 0.162),  # mid thigh
    (0.920, 0.205, 0.142),  # upper hip
    (0.995, 0.184, 0.128),  # cinched waist under twin-buckle belt
    (1.060, 0.192, 0.134),  # above belt
    (1.180, 0.218, 0.146),  # lower ribs
    (1.310, 0.236, 0.152),  # chest
    (1.400, 0.240, 0.124),  # shoulder base
    (1.465, 0.094, 0.088),  # neck opening
]
SMOCK_RINGS = resample_rows(SMOCK_CTRL, 50)


def smock_pt(u, t):
    # u in [0, 1] wraps from front-center slit (u=0 -> a=0, +Y front) around body back to front-center (u=1)
    # Open sheet from slit_gap to 2*pi - slit_gap below z=0.80 so there is a real V walking slit in front
    idx = round(t * (len(SMOCK_RINGS) - 1))
    z, w, h = SMOCK_RINGS[idx]
    slit_half = 0.18 * smoothstep(0.80, 0.535, z)
    a = slit_half + u * (2.0 * pi - 2.0 * slit_half)
    # Bold 3D vertical quilting channels (14 padded vertical tubes + subtle horizontal tack bands)
    quilt_chan = abs(sin(7.0 * a)) ** 0.58
    horiz_tack = 0.86 + 0.14 * abs(sin((z - 0.535) * pi / 0.115)) ** 0.55
    quilt_puff = 0.0135 * quilt_chan * horiz_tack
    drape = 0.006 * sin(5.0 * a + t * 2.4) + 0.004 * cos(3.0 * a - t * 3.1)
    rx = w + quilt_puff + drape
    ry = h + quilt_puff + drape
    return (-rx * sin(a), ry * cos(a), z)


def smock_color(u, t, p):
    x, y, z = p
    slit_half = 0.18 * smoothstep(0.80, 0.535, z)
    a = slit_half + u * (2.0 * pi - 2.0 * slit_half)
    # High-contrast quilted channel shading: deep dark stitched seam valleys + bright padded olive-slate crests
    quilt_chan = abs(sin(7.0 * a)) ** 0.52
    horiz_seam = 0.84 + 0.16 * abs(sin((z - 0.535) * pi / 0.115)) ** 0.45
    hem_soot = smoothstep(0.74, 0.535, z) * 0.46
    front_soot = max(0.0, cos(a)) * smoothstep(1.15, 0.65, z) * 0.14
    waist_ao = exp(-((z - 1.005) / 0.065) ** 2) * 0.25
    base_v = (0.38 + 0.68 * quilt_chan) * horiz_seam * (1.0 - hem_soot - front_soot - waist_ao)
    base_v = max(0.18, min(1.12, base_v))
    return (0.305 * base_v, 0.332 * base_v, 0.264 * base_v)


sheet(
    84,
    len(SMOCK_RINGS),
    smock_pt,
    SMOCK_MID,
    closed=False,
    weight_fn=smock_weights,
    color_fn=smock_color,
    jitter=True,
    mat_idx=MAT_CLOTH,
)


# =====================================================================
# 3. STIFF RIVETED BOILED-LEATHER SHOULDER YOKE / GORGET GUARD
#    Signature Concept C silhouette: broad leather mantle over shoulders,
#    pointed V-tab down front chest, curved back guard, perimeter iron rivets
# =====================================================================
def yoke_pt(u, t):
    # u around body (a=0 is +Y front, a=pi is -Y back)
    # t=0 is neck collar rim (z=1.47), t=1 is outer scalloped leather yoke hem
    a = u * 2.0 * pi
    front = max(0.0, cos(a))
    back = max(0.0, -cos(a))
    side = abs(sin(a))

    # Yoke hem drop: pointed V down front chest (z=1.20), broad shoulder pauldrons (z=1.29), curved back (z=1.24)
    z_top = 1.472 - 0.014 * front
    z_hem = 1.295 - 0.092 * (front ** 2.1) - 0.055 * (back ** 1.6) + 0.012 * (side ** 2.0)
    z = z_top + (z_hem - z_top) * (t ** 1.18)

    # Radial expansion from collar out over padded shoulders & chest
    # Smooth convex shoulder-cap curve so it clears the quilted sleeves cleanly
    cap = sin(t * pi * 0.62)
    rx = 0.098 + 0.195 * (t ** 0.78) + 0.022 * cap * side
    ry = 0.094 + 0.088 * (t ** 0.85) + 0.018 * front * t + 0.014 * back * t
    # Thick boiled-leather outer edge lip at t near 1
    lip = 0.005 * smoothstep(0.82, 1.0, t)
    return (-(rx + lip) * sin(a), (ry + lip) * cos(a), z)


def yoke_color(u, t, p):
    a = u * 2.0 * pi
    # Rich oiled brown boiled leather: lighter worn ridge over shoulders, darker border & collar seam
    shoulder_crest = sin(t * pi) * (0.65 + 0.35 * abs(sin(a)))
    rim_dark = smoothstep(0.85, 1.0, t) * 0.28
    neck_dark = (1.0 - smoothstep(0.0, 0.18, t)) * 0.22
    v = max(0.38, min(1.08, 0.74 + 0.30 * shoulder_crest - rim_dark - neck_dark))
    return (0.38 * v, 0.25 * v, 0.18 * v)


sheet(
    72,
    18,
    yoke_pt,
    YOKE_MID,
    closed=True,
    weight_fn=yoke_weights,
    color_fn=yoke_color,
    jitter=True,
    mat_idx=MAT_LEATHER,
)

# Stitched leather edge binding around the yoke perimeter + 12 forged iron rivets
for i in range(72):
    p0 = yoke_pt(i / 72.0, 0.99)
    p1 = yoke_pt(((i + 1) % 72) / 72.0, 0.99)
    thread(YOKE_DK, p0, p1, 0.0048, weights=yoke_weights(0, 0, p0), mat_idx=MAT_LEATHER)

# Forged iron rivets along the yoke perimeter (front V-point, chest, shoulders, back)
for i in range(12):
    u_riv = i / 12.0
    rp = yoke_pt(u_riv, 0.88)
    ang = u_riv * 2.0 * pi
    out_p = (rp[0] - 0.005 * sin(ang), rp[1] + 0.005 * cos(ang), rp[2])
    rivet(out_p[0], out_p[1], out_p[2], radius=0.0088, weights=yoke_weights(0, 0, out_p))


# =====================================================================
# 4. BROAD IRON-STUDDED TWIN-BUCKLE BELT + HANGING IRON UTILITY RINGS
# =====================================================================
loft(BELT_COL, [
    (0.955, 0, 0, 0.206, 0.146),
    (0.975, 0, 0, 0.208, 0.148),
    (1.008, 0, 0, 0.204, 0.145),
    (1.042, 0, 0, 0.208, 0.148),
    (1.060, 0, 0, 0.205, 0.146),
], fold=0.012, n=56, weight_fn=smock_weights, rings=9, mat_idx=MAT_LEATHER)

# Center leather divider groove between the twin straps
loft(YOKE_DK, [
    (1.001, 0, 0, 0.210, 0.150),
    (1.015, 0, 0, 0.210, 0.150),
], fold=0.006, n=48, weight_fn=smock_weights, rings=3, mat_idx=MAT_LEATHER)

belt_w = {'Hips': 0.50, 'Spine': 0.50}

# TWIN FORGED IRON BUCKLES stacked vertically at center front (signature Concept C detail!)
for bz in (0.980, 1.032):
    bh = 0.016
    bw = 0.036
    by = 0.155
    for zz in (bz - bh, bz + bh):
        thread(IRON_COL, (-bw, by, zz), (bw, by, zz), 0.0052, weights=belt_w, mat_idx=MAT_IRON)
    for xx in (-bw, bw):
        thread(IRON_COL, (xx, by, bz - bh), (xx, by, bz + bh), 0.0052, weights=belt_w, mat_idx=MAT_IRON)
    # Center iron prong
    thread(IRON_COL, (-bw, by + 0.002, bz), (0.008, by + 0.002, bz), 0.0036, weights=belt_w, mat_idx=MAT_IRON)

# Double row of forged iron studs around the belt
for i in range(14):
    ang = (i + 0.5) / 14.0 * 2.0 * pi
    if abs(sin(ang)) < 0.26 and cos(ang) > 0.0:
        continue  # skip center front where twin buckles sit
    sx = -0.210 * sin(ang)
    sy = 0.150 * cos(ang)
    for sz in (0.980, 1.032):
        rivet(sx, sy, sz, radius=0.0055, weights=belt_w)

# Hanging forged iron utility rings on left & right hips + riveted leather suspension tabs
for s in (-1, 1):
    hip_w = {'Hips': 0.72, 'Spine': 0.28}
    hx = s * 0.218
    hy = 0.018
    # Leather tab dropping from belt
    bead(YOKE_DK, hx, hy, 0.946, 0.012, 0.016, 0.026, weights=hip_w, mat_idx=MAT_LEATHER)
    rivet(hx + s * 0.009, hy, 0.954, radius=0.0048, weights=hip_w)
    # 3D forged iron utility ring hanging below tab (bold enough to read at gameplay distance)
    torus_ring(
        center=(hx + s * 0.008, hy, 0.900),
        normal=(s * 0.92, 0.35, 0.12),
        major_r=0.032,
        minor_r=0.0068,
        col=IRON_COL,
        weights=hip_w,
        mat_idx=MAT_IRON,
    )

# Compact boiled-leather forge pouch on rear-right hip
pouch_w = {'Hips': 0.75, 'Spine': 0.25}
bead(YOKE_MID, 0.168, -0.115, 0.930, 0.064, 0.046, 0.074, weights=pouch_w, mat_idx=MAT_LEATHER)
bead(YOKE_DK,  0.172, -0.132, 0.958, 0.066, 0.036, 0.038, weights=pouch_w, mat_idx=MAT_LEATHER)
rivet(0.176, -0.164, 0.944, radius=0.0060, weights=pouch_w)


# =====================================================================
# 5. PEAKED OILCLOTH HOOD + NATURAL ADULT HEAD IN DEEP 3D SHADOW + EYES
#    Uses the proven r5 natural-face & deep-shadow cavity technique,
#    upgraded with Concept C's structured PEAKED OILCLOTH BRIM silhouette!
# =====================================================================
# Structured oilcloth neck cowl tucking into the boiled-leather yoke
for i in range(3):
    z = 1.430 + 0.028 * i
    w = 0.158 - 0.014 * i
    loft(['2a2f29', '363c33', '2e342d'][i], [
        (z, 0, 0.012, w, 0.140),
        (z + 0.016, 0, 0.012, w + 0.005, 0.146),
        (z + 0.034, 0, 0.012, w - 0.006, 0.134),
    ], fold=0.028, n=56, weight_fn=collar_weights, rings=4, mat_idx=MAT_OILCL)

HOOD_PROFILE = [
    # (y, w, h, z, is_inner) — structured peaked oilcloth forge hood over 16.4 x 23.5 cm adult skull
    (-0.162, 0.020, 0.028, 1.632, False),  # 0: tidy tapered rear seam
    (-0.122, 0.088, 0.106, 1.652, False),  # 1: rear taper
    (-0.052, 0.121, 0.137, 1.658, False),  # 2: rear cranium
    ( 0.024, 0.127, 0.143, 1.660, False),  # 3: crown crest
    ( 0.098, 0.124, 0.139, 1.655, False),  # 4: front cowl
    ( 0.154, 0.119, 0.131, 1.648, False),  # 5: approaching brim
    ( 0.186, 0.113, 0.125, 1.642, False),  # 6: outer stiffened oilcloth rim crest
    ( 0.190, 0.107, 0.119, 1.640, True),   # 7: rounded brim front lip
    ( 0.178, 0.102, 0.115, 1.639, True),   # 8: inner folded hem
    ( 0.152, 0.100, 0.116, 1.640, True),   # 9: outer tunnel
    ( 0.120, 0.100, 0.118, 1.641, True),   # 10: mid-front tunnel
    ( 0.084, 0.101, 0.120, 1.643, True),   # 11: mid tunnel beside temples
    ( 0.046, 0.103, 0.122, 1.645, True),   # 12: deep tunnel beside ears
    ( 0.008, 0.104, 0.124, 1.646, True),   # 13: deep rear shadow cavity
    (-0.028, 0.101, 0.120, 1.646, True),   # 14: back lining behind skull
]


def hood_pt(u, t):
    a = 2 * pi * u
    idx = round(t * (len(HOOD_PROFILE) - 1))
    y, w, h, z, is_inner = HOOD_PROFILE[idx]
    # Oilcloth is stiffer than soft wool: cleaner, broader folds
    if not is_inner:
        q = 1.0 + 0.028 * sin(5 * a + t * 2.0) + 0.020 * sin(3 * a - t * 1.8)
    else:
        q = 1.0 + 0.036 * sin(4 * a + t * 2.6) + 0.020 * cos(6 * a - t * 2.0)

    brow = max(0.0, cos(a))
    # Signature Concept C PEAKED OILCLOTH BRIM: crisp central peak & forward spark-shield projection
    peak_crest = 0.030 * (brow ** 3.6) * smoothstep(0.12, 0.44, t) * (1.0 - smoothstep(0.54, 0.80, t))
    rim_factor = smoothstep(0.22, 0.46, t) * (1.0 - 0.62 * smoothstep(0.58, 1.0, t))
    y_over = (0.052 * (brow ** 1.15) + 0.022 * (brow ** 3.2)) * rim_factor
    z_dip = -0.026 * (brow ** 1.40) * rim_factor
    cheek_drape = -0.010 * max(0.0, -cos(a)) * rim_factor
    return (w + cheek_drape) * sin(a) * q, y + y_over + 0.004 * sin(3 * a), z + z_dip + peak_crest + h * cos(a) * q


def hood_color(u, t, p):
    a = 2 * pi * u
    # Outer oil-darkened olive-charcoal oilcloth (#333931 -> worn rim highlight)
    if t < 0.40:
        crest = max(0.0, cos(a)) * 0.14
        return (0.205 + crest * 0.35, 0.228 + crest * 0.38, 0.192 + crest * 0.30)
    if t < 0.56:
        k = smoothstep(0.40, 0.56, t)
        return (
            0.220 * (1.0 - k) + 0.115 * k,
            0.242 * (1.0 - k) + 0.122 * k,
            0.204 * (1.0 - k) + 0.104 * k,
        )
    # Deep natural 3D inner hood tunnel shadow (never flat 2D black)
    depth = smoothstep(0.56, 0.94, t)
    top_occ = 0.36 * max(0.0, cos(a)) * (0.35 + 0.65 * depth)
    fold_ao = -0.055 * sin(4 * a + t * 2.6) * (1.0 - 0.50 * depth)
    occ = max(0.0, min(1.0, depth * 0.90 + top_occ + fold_ao))
    lip_r, lip_g, lip_b = 0.115, 0.122, 0.104
    deep_r, deep_g, deep_b = 0.036, 0.038, 0.036
    k = occ ** 1.08
    return (
        lip_r * (1.0 - k) + deep_r * k,
        lip_g * (1.0 - k) + deep_g * k,
        lip_b * (1.0 - k) + deep_b * k,
    )


sheet(
    64,
    len(HOOD_PROFILE),
    hood_pt,
    HOOD_BASE,
    closed=True,
    weight_fn=head_weights,
    color_fn=hood_color,
    mat_fn=lambda u, t: MAT_LINING if t >= 0.50 else MAT_OILCL,
)

# Stitched leather-piped oilcloth brim edge along the outer hood rim (index 6 of 14)
rim_t = 6.0 / (len(HOOD_PROFILE) - 1)
for i in range(64):
    p0 = hood_pt(i / 64.0, rim_t)
    p1 = hood_pt((i + 0.65) / 64.0, rim_t)
    thread(HOOD_RIM, p0, p1, 0.0022, weights={'Head': 1.0}, mat_idx=MAT_LEATHER)


# FULL-SIZED NORMAL ADULT HUMAN HEAD & FACE IN DEEP HOOD SHADOW (proven r5 geometry & shading)
HEAD_CTRL = [
    (1.455, 0.056, 0.060, 0.008),
    (1.490, 0.057, 0.062, 0.011),
    (1.514, 0.060, 0.070, 0.017),
    (1.528, 0.060, 0.086, 0.023),
    (1.552, 0.069, 0.094, 0.023),
    (1.582, 0.076, 0.098, 0.022),
    (1.612, 0.080, 0.100, 0.021),
    (1.642, 0.082, 0.101, 0.021),
    (1.682, 0.080, 0.099, 0.019),
    (1.722, 0.067, 0.083, 0.015),
    (1.748, 0.038, 0.047, 0.012),
    (1.760, 0.006, 0.008, 0.010),
]
HEAD_RINGS = resample_rows(HEAD_CTRL, 44)


def face_point(u, t):
    phi = -(u - 0.5) * 2.0 * pi
    s_phi = sin(phi)
    c_phi = cos(phi)
    front = max(0.0, c_phi)
    idx = round(t * (len(HEAD_RINGS) - 1))
    z, rx, ry, y_off = HEAD_RINGS[idx]

    relief = 0.0
    if front > 0.05 and z > 1.505 and z < 1.715:
        brow_g = exp(-((z - 1.660) / 0.014) ** 2) * exp(-(phi / 0.52) ** 2)
        relief += 0.006 * brow_g
        for sign in (-1.0, 1.0):
            eye_g = exp(-((z - 1.638) / 0.015) ** 2) * exp(-((phi - sign * 0.37) / 0.20) ** 2)
            relief -= 0.0065 * eye_g
        nose_bridge = exp(-((z - 1.616) / 0.022) ** 2) * exp(-(phi / 0.115) ** 2)
        nose_tip = exp(-((z - 1.593) / 0.012) ** 2) * exp(-(phi / 0.130) ** 2)
        relief += 0.014 * nose_bridge + 0.016 * nose_tip
        for sign in (-1.0, 1.0):
            ala = exp(-((z - 1.590) / 0.008) ** 2) * exp(-((phi - sign * 0.155) / 0.085) ** 2)
            relief += 0.005 * ala
        for sign in (-1.0, 1.0):
            cheek = exp(-((z - 1.606) / 0.020) ** 2) * exp(-((phi - sign * 0.46) / 0.24) ** 2)
            relief += 0.005 * cheek
        upper_lip = exp(-((z - 1.569) / 0.0055) ** 2) * exp(-(phi / 0.21) ** 2)
        mouth_line = exp(-((z - 1.563) / 0.0032) ** 2) * exp(-(phi / 0.22) ** 2)
        lower_lip = exp(-((z - 1.557) / 0.0055) ** 2) * exp(-(phi / 0.19) ** 2)
        relief += 0.0048 * upper_lip - 0.0030 * mouth_line + 0.0045 * lower_lip
        chin = exp(-((z - 1.533) / 0.014) ** 2) * exp(-(phi / 0.25) ** 2)
        relief += 0.0085 * chin

    return (rx * s_phi, y_off + (ry + relief) * c_phi, z)


def face_color(u, t, p):
    x, y, z = p
    phi = -(u - 0.5) * 2.0 * pi
    front = max(0.0, cos(phi))
    lower_face = 1.0 - smoothstep(1.535, 1.632, z)
    chin_above = smoothstep(1.500, 1.530, z)
    center_front = smoothstep(0.32, 0.94, front) ** 1.35
    vis = 0.06 + 0.44 * lower_face * chin_above * center_front
    under_nose = 0.08 * exp(-((z - 1.580) / 0.007) ** 2) * exp(-(phi / 0.16) ** 2)
    mouth_seam = 0.07 * exp(-((z - 1.563) / 0.004) ** 2) * exp(-(phi / 0.20) ** 2)
    vis = max(0.02, min(0.54, vis - under_nose - mouth_seam))
    sh_r, sh_g, sh_b = 0.042, 0.036, 0.036
    sk_r, sk_g, sk_b = 0.215, 0.170, 0.146
    return (
        sh_r + (sk_r - sh_r) * vis,
        sh_g + (sk_g - sh_g) * vis,
        sh_b + (sk_b - sh_b) * vis,
    )


sheet(
    56,
    len(HEAD_RINGS),
    face_point,
    DARK,
    closed=True,
    weight_fn=head_weights,
    color_fn=face_color,
    jitter=False,
    mat_idx=MAT_SKIN,
)

# Piercing multicolored Rylmwalker eyes (6.3 cm adult IPD, set cleanly in shadowed orbital plane)
for s, col, mat_eye in ((-1, '6bece4', MAT_EYE_L), (1, 'f5b572', MAT_EYE_R)):
    bead('1a1414', 0.0315 * s, 0.110, 1.6425, 0.0138, 0.0045, 0.0024, n=16, tilt=0.10 * s, weights={'Head': 1.0}, mat_idx=MAT_SKIN, jitter=False)
    bead(col,      0.0315 * s, 0.1095, 1.6378, 0.0114, 0.0042, 0.0040, n=16, tilt=0.10 * s, weights={'Head': 1.0}, mat_idx=mat_eye, jitter=False)


# =====================================================================
# 6. BUILD MESH + PBR MATERIALS + 28-BONE ARMATURE + GLB EXPORT
# =====================================================================
mesh = b.data.meshes.new('Furnace Smock Mesh')
mesh.from_pydata(V, [], F)
mesh.update()

obj = b.data.objects.new('Furnace Smock', mesh)
b.context.collection.objects.link(obj)

attr = mesh.color_attributes.new(name='Color', type='FLOAT_COLOR', domain='POINT')
for c_item, val in zip(attr.data, C):
    c_item.color = val

# (name, roughness, specular, metallic, emis_col, emis_str)
MAT_SPECS = [
    ('Quilted canvas',  0.88, 0.16, 0.00, None,                    0.00),
    ('Boiled leather',  0.60, 0.32, 0.00, None,                    0.00),
    ('Forged iron',     0.42, 0.50, 0.82, None,                    0.00),
    ('Oilcloth hood',   0.72, 0.24, 0.00, None,                    0.00),
    ('Hood lining',     0.95, 0.06, 0.00, None,                    0.00),
    ('Shadow skin',     0.88, 0.08, 0.00, None,                    0.00),
    ('Rylm eye cyan',   0.20, 0.50, 0.00, (0.03, 0.94, 0.98, 1.0), 1.55),
    ('Rylm eye gold',   0.20, 0.50, 0.00, (1.00, 0.78, 0.10, 1.0), 1.55),
]
for name, rough, spec, metal, emis_col, emis_str in MAT_SPECS:
    mat = b.data.materials.new(name)
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    links = mat.node_tree.links
    shader = nodes.get('Principled BSDF')
    shader.inputs['Roughness'].default_value = rough
    shader.inputs['Metallic'].default_value = metal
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

for poly, mi in zip(mesh.polygons, MAT_IDX):
    poly.use_smooth = True
    poly.material_index = mi

# --- Armature (28-bone humanoid + 5 secondary smock skirt bones) ---
arm_data = b.data.armatures.new('Skeleton')
arm_obj = b.data.objects.new('Armature', arm_data)
b.context.collection.objects.link(arm_obj)

b.context.view_layer.objects.active = arm_obj
b.ops.object.mode_set(mode='EDIT')

FWD = Vector((0.0, 1.0, 0.0))
UP = Vector((0.0, 0.0, 1.0))

BONES = [
    ('Root',        None,         ( 0.000,  0.000, 0.000), ( 0.000,  0.000, 0.140), FWD),
    ('Hips',        'Root',       ( 0.000,  0.000, 0.940), ( 0.000,  0.000, 1.030), FWD),
    ('Spine',       'Hips',       ( 0.000,  0.000, 1.030), ( 0.000,  0.000, 1.150), FWD),
    ('Spine1',      'Spine',      ( 0.000,  0.000, 1.150), ( 0.000,  0.000, 1.280), FWD),
    ('Chest',       'Spine1',     ( 0.000,  0.000, 1.280), ( 0.000,  0.000, 1.430), FWD),
    ('Neck',        'Chest',      ( 0.000,  0.000, 1.430), ( 0.000,  0.010, 1.525), FWD),
    ('Head',        'Neck',       ( 0.000,  0.010, 1.525), ( 0.000,  0.020, 1.760), FWD),

    # 5 secondary smock skirt bones for clean stride/crouch drape
    ('SmockBack1',  'Hips',       ( 0.000, -0.125, 0.940), ( 0.000, -0.155, 0.760), FWD),
    ('SmockBack2',  'SmockBack1', ( 0.000, -0.155, 0.760), ( 0.000, -0.185, 0.575), FWD),
    ('SmockSide.L', 'Hips',       (-0.185,  0.000, 0.920), (-0.265,  0.000, 0.585), FWD),
    ('SmockSide.R', 'Hips',       ( 0.185,  0.000, 0.920), ( 0.265,  0.000, 0.585), FWD),
    ('SmockFront',  'Hips',       ( 0.000,  0.125, 0.940), ( 0.000,  0.165, 0.620), FWD),

    # Left arm (-X when facing +Y)
    ('Shoulder.L',  'Chest',      (-0.055,  0.000, 1.375), (-0.186,  0.000, 1.398), FWD),
    ('UpperArm.L',  'Shoulder.L', (-0.186,  0.000, 1.398), (-0.274,  0.000, 1.135), FWD),
    ('LowerArm.L',  'UpperArm.L', (-0.274,  0.000, 1.135), (-0.308,  0.048, 0.868), FWD),
    ('Hand.L',      'LowerArm.L', (-0.308,  0.048, 0.868), (-0.310,  0.053, 0.768), FWD),

    # Right arm (+X when facing +Y)
    ('Shoulder.R',  'Chest',      ( 0.055,  0.000, 1.375), ( 0.186,  0.000, 1.398), FWD),
    ('UpperArm.R',  'Shoulder.R', ( 0.186,  0.000, 1.398), ( 0.274,  0.000, 1.135), FWD),
    ('LowerArm.R',  'UpperArm.R', ( 0.274,  0.000, 1.135), ( 0.308,  0.048, 0.868), FWD),
    ('Hand.R',      'LowerArm.R', ( 0.308,  0.048, 0.868), ( 0.310,  0.053, 0.768), FWD),

    # Left leg
    ('UpperLeg.L',  'Hips',       (-0.102,  0.000, 0.920), (-0.120,  0.015, 0.510), FWD),
    ('LowerLeg.L',  'UpperLeg.L', (-0.120,  0.015, 0.510), (-0.118,  0.000, 0.140), FWD),
    ('Foot.L',      'LowerLeg.L', (-0.118,  0.000, 0.140), (-0.118,  0.120, 0.040), UP),
    ('Toes.L',      'Foot.L',     (-0.118,  0.120, 0.040), (-0.118,  0.200, 0.030), UP),

    # Right leg
    ('UpperLeg.R',  'Hips',       ( 0.102,  0.000, 0.920), ( 0.120,  0.015, 0.510), FWD),
    ('LowerLeg.R',  'UpperLeg.R', ( 0.120,  0.015, 0.510), ( 0.118,  0.000, 0.140), FWD),
    ('Foot.R',      'LowerLeg.R', ( 0.118,  0.000, 0.140), ( 0.118,  0.120, 0.040), UP),
    ('Toes.R',      'Foot.R',     ( 0.118,  0.120, 0.040), ( 0.118,  0.200, 0.030), UP),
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

obj.parent = arm_obj
mod = obj.modifiers.new(name='Armature', type='ARMATURE')
mod.object = arm_obj

vgroups = {bname: obj.vertex_groups.new(name=bname) for bname, _, _, _, _ in BONES}
for vi, wd in enumerate(W):
    for bname, wt in wd.items():
        if bname in vgroups and wt > 1e-4:
            vgroups[bname].add([vi], wt, 'REPLACE')

# Attach 7-layer volumetric dark-mist hood veil + luminous eye-glow halos (rigged to Head)
build_hood_mist_and_halos(
    arm_obj,
    eye_cyan_rgb=(0.04, 0.94, 0.98),
    eye_gold_rgb=(1.00, 0.78, 0.10),
    halo_strength=1.35,
    halo_peak_alpha=0.44,
    mist_density=1.05,
    seed=41,
)

print('Triangles', sum(len(f) - 2 for f in F), 'Bones', len(BONES))
b.ops.export_scene.gltf(
    filepath=str(Path(__file__).with_suffix('.glb')),
    export_vertex_color='ACTIVE',
    export_yup=True,
    export_skins=True,
    export_all_influences=False,
)
