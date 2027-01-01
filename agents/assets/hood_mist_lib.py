"""Shared Blender 4.3 builder for volumetric dark-mist hood shadows and luminous Rylmwalker eye halos.

Creates two clean child Mesh objects parented to the character's Armature (100% rigged to `Head`):
  1. `HoodMist` — 7 depth-stepped, cupped translucent shells mapped to a packed 512x512 (2x2 atlas)
     organic FBM dark-mist RGBA texture. Produces real 3D parallax, wispy cloud depth, soft
     zero-edge feathering, and carved eye-piercing windows.
  2. `EyeHalos` — soft translucent emissive aura shells mapped to a packed 128x128 Gaussian RGBA
     texture so the glowing cyan/gold Rylmwalker eyes scatter light into the dark hood mist.

Uses standard glTF 2.0 `baseColorTexture` RGBA + `alphaMode: BLEND` (zero vertex-alpha warnings,
works identically in Godot 4.8 Compatibility/llvmpipe and Forward+).
"""
import bpy as b
from math import sin, cos, pi, exp, sqrt
import numpy as np


def _smoothstep_arr(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def _value_noise_2d(gx, gy, seed):
    rng = np.random.RandomState(seed)
    grid_h, grid_w = 32, 32
    table = rng.rand(grid_h, grid_w).astype(np.float32)

    ix = np.floor(gx).astype(np.int32)
    iy = np.floor(gy).astype(np.int32)
    fx = gx - ix
    fy = gy - iy
    ux = fx * fx * (3.0 - 2.0 * fx)
    uy = fy * fy * (3.0 - 2.0 * fy)

    x0 = ix % grid_w
    x1 = (ix + 1) % grid_w
    y0 = iy % grid_h
    y1 = (iy + 1) % grid_h

    v00 = table[y0, x0]
    v10 = table[y0, x1]
    v01 = table[y1, x0]
    v11 = table[y1, x1]
    return (v00 * (1.0 - ux) + v10 * ux) * (1.0 - uy) + (v01 * (1.0 - ux) + v11 * ux) * uy


def _fbm_2d(u, v, seed):
    val = np.zeros_like(u, dtype=np.float32)
    amp = 0.50
    freq = 3.2
    for oct_i in range(4):
        val += amp * _value_noise_2d(u * freq + oct_i * 3.7, v * freq - oct_i * 2.1, seed + oct_i * 19)
        freq *= 2.05
        amp *= 0.50
    return val


def _make_mist_atlas_image(name='HoodMistAtlas', mist_density=1.0, seed=17):
    """Build a 512x512 RGBA 2x2 atlas of 4 distinct wispy dark-mist tiles (each 256x256)."""
    tile = 256
    size = tile * 2
    img = b.data.images.new(name, width=size, height=size, alpha=True, float_buffer=False)
    rgba = np.zeros((size, size, 4), dtype=np.float32)

    # Normalized tile coords: nx in [-1, 1] (left to right), nz in [-1, 1] (bottom to top)
    lin = np.linspace(-1.0, 1.0, tile, dtype=np.float32)
    nx, nz = np.meshgrid(lin, lin)
    # Corresponding world-space eye offsets on the mist shell (rx~0.095, rz~0.106, zc~1.633)
    # Eyes sit at x = +-0.0315 (nx ~ +-0.33), z = 1.6378 (nz ~ +0.05)
    eye_l = np.exp(-(((nx + 0.33) / 0.23) ** 2 + ((nz - 0.06) / 0.15) ** 2))
    eye_r = np.exp(-(((nx - 0.33) / 0.23) ** 2 + ((nz - 0.06) / 0.15) ** 2))
    eye_mask = np.minimum(1.0, eye_l + eye_r)

    # Soft elliptical radial edge fade -> strictly 0.0 at tile borders (no hard seams ever)
    rad = np.sqrt((nx * 1.04) ** 2 + (nz * 1.00) ** 2)
    edge_fade = _smoothstep_arr(0.96, 0.24, rad)

    # Vertical mist profile: dense moody shadow under the brow/temples & mid-face,
    # wispy feathered tendrils over the lower jaw/chin so normal human form softly dissolves
    brow_grad = 0.42 + 0.64 * _smoothstep_arr(-0.82, 0.42, nz)

    # 4 tiles: (row, col, base_alpha, eye_clear, tile_seed, tint_core, tint_wisp)
    # Deep abyssal recessed core (linear 0.004..0.010 -> sRGB 12..25) contrasted against
    # visibly wispy cool-charcoal dark mist tendrils (linear 0.032..0.068 -> sRGB 48..76)
    tiles = [
        (0, 0, 0.56, 0.92, seed + 1,   (0.004, 0.003, 0.006), (0.028, 0.024, 0.034)),  # deep inner recess
        (0, 1, 0.44, 0.88, seed + 37,  (0.006, 0.005, 0.009), (0.040, 0.035, 0.048)),  # mid-deep billows
        (1, 0, 0.34, 0.84, seed + 73,  (0.010, 0.009, 0.014), (0.054, 0.048, 0.064)),  # mid-front wisps
        (1, 1, 0.26, 0.78, seed + 109, (0.016, 0.014, 0.022), (0.072, 0.065, 0.084)),  # outer airy tendrils
    ]

    for row, col, base_a, eye_clr, tseed, t_core, t_wisp in tiles:
        # Domain-warped FBM for organic curling dark-mist tendrils
        u0 = (nx + 1.0) * 0.5
        v0 = (nz + 1.0) * 0.5
        warp_x = (_fbm_2d(u0 + 0.3, v0 + 0.1, tseed + 5) - 0.5) * 0.48
        warp_y = (_fbm_2d(u0 - 0.2, v0 + 0.4, tseed + 11) - 0.5) * 0.48
        cloud = _fbm_2d(u0 + warp_x, v0 + warp_y, tseed)
        # Sculpt pronounced wispy cloud contrast so mist reads unmistakably as volumetric vapor
        wisp = np.clip((cloud - 0.22) / 0.58, 0.0, 1.0) ** 1.35
        # Keep deeper layers fuller for real shadow concealment, outer layers more wispy & filamentous
        floor_d = 0.38 if (row == 0 and col == 0) else (0.24 if row == 0 else 0.10)
        density = floor_d + (1.0 - floor_d) * wisp

        alpha = np.clip(base_a * mist_density * edge_fade * brow_grad * density * (1.0 - eye_clr * eye_mask), 0.0, 0.94)
        # Smoky tendrils catch faint cool ambient light; dense inner pockets stay abyssal dark
        wisp_bright = np.clip(wisp * 1.15, 0.0, 1.0)
        y0, y1 = row * tile, (row + 1) * tile
        x0, x1 = col * tile, (col + 1) * tile
        rgba[y0:y1, x0:x1, 0] = t_core[0] * (1.0 - wisp_bright) + t_wisp[0] * wisp_bright
        rgba[y0:y1, x0:x1, 1] = t_core[1] * (1.0 - wisp_bright) + t_wisp[1] * wisp_bright
        rgba[y0:y1, x0:x1, 2] = t_core[2] * (1.0 - wisp_bright) + t_wisp[2] * wisp_bright
        rgba[y0:y1, x0:x1, 3] = alpha

    img.pixels.foreach_set(rgba.ravel())
    img.pack()
    return img


def _make_halo_image(name='EyeHaloTex', rgb=(0.25, 0.98, 1.0), peak_alpha=0.46):
    """Build a 128x128 soft Gaussian luminous glow texture for eye light scattering in hood mist."""
    size = 128
    img = b.data.images.new(name, width=size, height=size, alpha=True, float_buffer=False)
    lin = np.linspace(-1.0, 1.0, size, dtype=np.float32)
    nx, nz = np.meshgrid(lin, lin)
    r2 = nx * nx + nz * nz
    rad = np.sqrt(r2)
    # Soft core + broad atmospheric scatter, strictly 0 at perimeter
    glow = (0.65 * np.exp(-5.5 * r2) + 0.35 * np.exp(-2.1 * r2)) * _smoothstep_arr(0.98, 0.45, rad)
    rgba = np.zeros((size, size, 4), dtype=np.float32)
    rgba[:, :, 0] = rgb[0]
    rgba[:, :, 1] = rgb[1]
    rgba[:, :, 2] = rgb[2]
    rgba[:, :, 3] = np.clip(peak_alpha * glow, 0.0, 1.0)
    img.pixels.foreach_set(rgba.ravel())
    img.pack()
    return img


def _make_textured_blend_material(name, img, emis_rgb=None, emis_strength=0.0):
    mat = b.data.materials.new(name)
    mat.use_nodes = True
    mat.use_backface_culling = True
    mat.blend_method = 'BLEND'
    nodes = mat.node_tree.nodes
    links = mat.node_tree.links
    shader = nodes.get('Principled BSDF')
    shader.inputs['Roughness'].default_value = 1.0
    if 'Specular IOR Level' in shader.inputs:
        shader.inputs['Specular IOR Level'].default_value = 0.0

    tex = nodes.new('ShaderNodeTexImage')
    tex.image = img
    tex.extension = 'CLIP'
    links.new(tex.outputs['Color'], shader.inputs['Base Color'])
    links.new(tex.outputs['Alpha'], shader.inputs['Alpha'])
    if emis_rgb is not None and emis_strength > 0.0:
        shader.inputs['Emission Color'].default_value = (emis_rgb[0], emis_rgb[1], emis_rgb[2], 1.0)
        shader.inputs['Emission Strength'].default_value = emis_strength
    return mat


def _bind_head_mesh(name, verts, faces, uvs, mat_indices, materials, arm_obj):
    mesh = b.data.meshes.new(name + 'Mesh')
    mesh.from_pydata(verts, [], faces)
    mesh.update()

    uv_layer = mesh.uv_layers.new(name='UVMap')
    for poly, mi in zip(mesh.polygons, mat_indices):
        poly.use_smooth = True
        poly.material_index = mi
        for loop_idx in poly.loop_indices:
            vi = mesh.loops[loop_idx].vertex_index
            uv_layer.data[loop_idx].uv = uvs[vi]

    obj = b.data.objects.new(name, mesh)
    b.context.collection.objects.link(obj)
    for m in materials:
        obj.data.materials.append(m)

    obj.parent = arm_obj
    mod = obj.modifiers.new(name='Armature', type='ARMATURE')
    mod.object = arm_obj
    vg = obj.vertex_groups.new(name='Head')
    vg.add(list(range(len(verts))), 1.0, 'REPLACE')
    return obj


def build_hood_mist_and_halos(
    arm_obj,
    eye_cyan_rgb=(0.18, 0.98, 1.00),
    eye_gold_rgb=(1.00, 0.90, 0.36),
    halo_strength=1.75,
    halo_peak_alpha=0.44,
    mist_density=1.0,
    seed=17,
):
    """Attach `HoodMist` (7-layer volumetric dark mist) and `EyeHalos` to `arm_obj`."""
    # --- 1. HoodMist: 7 depth-stepped cupped shells ordered strictly back-to-front ---
    mist_img = _make_mist_atlas_image('HoodMistAtlas', mist_density=mist_density, seed=seed)
    mist_mat = _make_textured_blend_material('Hood mist', mist_img)

    # (y_center, rx, rz, z_center, cup_depth, tile_col, tile_row)
    MIST_LAYERS = [
        (0.128, 0.088, 0.102, 1.622, 0.042, 0, 0),  # 0: deepest face-hugging mist
        (0.139, 0.092, 0.105, 1.626, 0.044, 1, 0),  # 1: inner recessed cloud
        (0.150, 0.095, 0.107, 1.630, 0.045, 0, 1),  # 2: mid-deep wisp layer
        (0.161, 0.097, 0.108, 1.634, 0.044, 1, 0),  # 3: mid cavity cloud
        (0.172, 0.098, 0.108, 1.637, 0.042, 0, 1),  # 4: mid-front wisp veil
        (0.182, 0.098, 0.106, 1.640, 0.039, 1, 1),  # 5: outer soft mist tendrils
        (0.191, 0.096, 0.103, 1.643, 0.036, 1, 1),  # 6: frontmost feathered haze
    ]

    mv, mf, muv, mmi = [], [], [], []
    nu, nv = 24, 20
    for li, (yc, rx, rz, zc, cup, tcol, trow) in enumerate(MIST_LAYERS):
        base = len(mv)
        u0 = tcol * 0.5 + 0.01
        v0 = trow * 0.5 + 0.01
        span = 0.48
        # Slight horizontal flip on alternating layers for richer non-repeating 3D parallax
        flip_u = (li % 2 == 1)
        for j in range(nv):
            tv = j / (nv - 1)
            nz = (tv - 0.5) * 2.0
            for i in range(nu):
                tu = i / (nu - 1)
                # Right-to-left in X so CCW normals face +Y (out of the hood opening)
                nx = (0.5 - tu) * 2.0
                r2 = nx * nx + nz * nz
                x = rx * nx
                z = zc + rz * nz
                y = yc - cup * min(1.35, r2) + 0.008 * max(0.0, nz)
                y += 0.0032 * sin(nx * 4.2 + li * 1.3) * cos(nz * 3.6 - li * 0.8)
                mv.append((x, y, z))
                uu = u0 + ((1.0 - tu) if flip_u else tu) * span
                vv = v0 + tv * span
                muv.append((uu, vv))
                if j and i:
                    a = base + j * nu + i
                    d = base + j * nu + (i - 1)
                    mf.append((d - nu, a - nu, a, d))
                    mmi.append(0)

    _bind_head_mesh('HoodMist', mv, mf, muv, mmi, [mist_mat], arm_obj)

    # --- 2. EyeHalos: soft emissive mist-scattering glow around each Rylmwalker eye ---
    halo_l_img = _make_halo_image('EyeHaloCyanTex', rgb=eye_cyan_rgb, peak_alpha=halo_peak_alpha)
    halo_r_img = _make_halo_image('EyeHaloGoldTex', rgb=eye_gold_rgb, peak_alpha=halo_peak_alpha)
    halo_l_mat = _make_textured_blend_material('Eye halo cyan', halo_l_img, emis_rgb=eye_cyan_rgb, emis_strength=halo_strength)
    halo_r_mat = _make_textured_blend_material('Eye halo gold', halo_r_img, emis_rgb=eye_gold_rgb, emis_strength=halo_strength)

    hv, hf, huv, hmi = [], [], [], []
    hnu, hnv = 12, 10
    for s, mat_i in ((-1, 0), (1, 1)):
        for hy, hrx, hrz in (
            (0.121, 0.024, 0.014),
            (0.134, 0.032, 0.019),
        ):
            base = len(hv)
            for j in range(hnv):
                tv = j / (hnv - 1)
                nz = (tv - 0.5) * 2.0
                for i in range(hnu):
                    tu = i / (hnu - 1)
                    nx = (0.5 - tu) * 2.0
                    r2 = nx * nx + nz * nz
                    x = 0.0315 * s + hrx * nx
                    z = 1.6378 + hrz * nz + 0.0018 * s * nx
                    y = hy - 0.005 * r2
                    hv.append((x, y, z))
                    huv.append((tu, tv))
                    if j and i:
                        a = base + j * hnu + i
                        d = base + j * hnu + (i - 1)
                        hf.append((d - hnu, a - hnu, a, d))
                        hmi.append(mat_i)

    _bind_head_mesh('EyeHalos', hv, hf, huv, hmi, [halo_l_mat, halo_r_mat], arm_obj)
