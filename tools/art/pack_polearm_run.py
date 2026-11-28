#!/usr/bin/env python3
"""Register the whole-body one-handed sprint artwork and bake vetted inbetweens."""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage
from scipy.interpolate import RBFInterpolator

ROOT = Path(__file__).resolve().parents[2]
WIDTH, HEIGHT = 416, 256
ROOT_X, FLOOR = 190, 239
LEFT_PAD, TOP_PAD = 128, 64
RUN_ART_SCALE = np.array((208/256*.89, 208/256))
IDLE_ART_SCALE = np.array((314/384, 194/256))
# Idle maintains its separate 384x256 artwork and draw rectangle (314x194).
IDLE_SPEAR_TIP = np.array((305, 41))
IDLE_SPEAR_BUTT = np.array((76, 154))
STANDING_SPEAR_LENGTH = np.linalg.norm(
    (IDLE_SPEAR_TIP-IDLE_SPEAR_BUTT)*IDLE_ART_SCALE
)
RES = Image.Resampling.LANCZOS
FACTOR = 0.75
# Hip and floor read off the original 384 x 341 source cels.
HIPS = [229, 235, 231, 229, 228, 227, 224, 219, 226, 229, 230, 226]
FLOORS = [323, 323, 324, 322, 329, 324, 327, 324, 327, 329, 331, 324]
# Near: knee, ankle, sole; far: knee, ankle, sole. Preserve leg identity across swaps.
FEET = [
    [(277,249),(308,300),(315,322),(151,255),(113,300),(117,319)],
    [(264,241),(235,302),(243,322),(178,244),(136,262),(134,278)],
    [(218,254),(196,302),(206,323),(265,193),(237,215),(231,226)],
    [(193,247),(164,301),(177,321),(253,194),(233,246),(233,267)],
    [(156,251),(124,307),(131,328),(278,181),(246,252),(250,270)],
    [(143,250),(90,294),(83,309),(276,231),(306,278),(319,295)],
    [(141,251),(91,291),(86,298),(278,254),(308,303),(313,326)],
    [(159,248),(145,263),(145,279),(245,247),(215,302),(228,323)],
    [(247,222),(182,258),(184,278),(224,254),(199,305),(209,326)],
    [(268,198),(238,242),(237,262),(185,248),(158,305),(169,328)],
    [(288,197),(278,274),(293,286),(138,260),(98,308),(102,330)],
    [(289,230),(323,278),(341,292),(150,258),(96,295),(90,310)],
]
EXTRA = [2,1,1,1,1,0,2,1,0,1,1,1]
SAFE_TOP = 142
SOURCE = ROOT / "tools/art/source/hero_polearm_run.png"
ENTRY_SOURCE = ROOT / "tools/art/source/hero_polearm_entry.png"
ENTRY_POSES = [(386,485,.48),(384,485,.48),(446,483,.48),(446,483,.48)]
# Legacy short spear tip and butt in the unscaled painted source cells.
RUN_WEAPON = [
    ((22,132),(219,183)), ((22,132),(223,190)), ((22,132),(226,190)),
    ((23,132),(212,186)), ((22,136),(213,188)), ((22,136),(211,186)),
    ((22,137),(214,192)), ((22,137),(211,190)), ((22,137),(212,188)),
    ((22,133),(207,186)), ((23,133),(216,184)), ((23,133),(219,186)),
]
ENTRY_WEAPON = [
    ((724,59),(174,331)), ((94,29),(323,318)),
    ((53,217),(437,238)), ((26,239),(433,243)),
]
RUN_GRIP = [(161,171),(166,175),(165,174),(171,174),(165,179),(164,173),
            (172,179),(172,179),(170,177),(208,177),(166,177),(165,175)]
ENTRY_GRIP = [(279,280),(267,247),(331,233),(314,244)]
# Screen-space angle toward blade. With Godot's y-down plane, -235° points
# back/down 55°. From idle, the startup rolls the same weapon over the shoulder.
RUN_ANGLE = -235.0
ENTRY_ANGLES = [-42.0,-91.0,-143.0,-194.0]
ENTRY_GRIP_FRACTIONS = [.49,.58,.51,.49]
ENTRY_BLADE_EXTENTS = [61.0,57.0,65.0,62.0]
Y, X = np.indices((HEIGHT, WIDTH), dtype=np.float32)


def clean(cell):
    pixels = np.array(cell.convert("RGBA"))
    alpha = pixels[..., 3].astype(np.float32)
    pixels[..., 3] = np.clip((alpha - 18.0) * (255.0 / 234.0), 0, 255).astype(np.uint8)
    pixels[pixels[..., 3] == 0] = 0
    return Image.fromarray(pixels)


def register(cell, hip, floor, factor=FACTOR, wide=False):
    size = tuple(round(p * factor) for p in cell.size)
    ox, oy = round(ROOT_X - hip * factor), round(FLOOR - floor * factor)
    width, height = WIDTH, HEIGHT
    if wide:
        ox, oy = ox + LEFT_PAD, oy + TOP_PAD
        width, height = width + LEFT_PAD, height + TOP_PAD
    out = Image.new("RGBA", (width, height))
    out.paste(clean(cell).resize(size, RES), (ox, oy))
    return out, (ox, oy)


def add_padding(cell):
    padded = Image.new("RGBA", (WIDTH+LEFT_PAD, HEIGHT+TOP_PAD))
    padded.paste(cell, (LEFT_PAD, TOP_PAD))
    return padded


def sample_rgba(image, y, x):
    return np.stack(
        [ndimage.map_coordinates(image[...,k],(y,x),order=1,mode="constant") for k in range(4)],
        axis=-1,
    )


def standing_weapon():
    # Sample the tip, unobscured section of shaft, butt and attached ribbon
    # from actual gameplay idle art rather than stretching the short variant.
    source = Image.open(ROOT/"assets/motion/thrust.png").convert("RGBA").crop((0,0,384,256))
    rgba = np.asarray(source).astype(np.float32)/255.0
    rgba[..., :3] *= rgba[..., 3:]
    ribbon = Image.new("L", source.size)
    ImageDraw.Draw(ribbon).polygon(
        [(242,79),(248,80),(250,88),(253,101),(252,118),(245,120),
         (242,134),(231,135),(226,114),(229,106),(236,97),(240,91),(240,83)],
        fill=255,
    )
    ribbon_rgba = rgba*(np.asarray(ribbon).astype(np.float32)[...,None]/255.0)
    y, x = np.indices(rgba.shape[:2])
    delta = (np.stack((x,y),axis=-1)-IDLE_SPEAR_TIP)*IDLE_ART_SCALE
    axis = (IDLE_SPEAR_BUTT-IDLE_SPEAR_TIP)*IDLE_ART_SCALE/STANDING_SPEAR_LENGTH
    on_axis = delta@axis
    stripe = (rgba[...,3]>.25) & (np.abs(delta@np.array((-axis[1],axis[0])))<6)
    tip = np.min(on_axis[stripe & (np.abs(on_axis)<8)])
    butt = np.max(on_axis[stripe & (np.abs(on_axis-STANDING_SPEAR_LENGTH)<8)])
    return rgba, ribbon_rgba, butt-tip


def paint_weapon(size, grip, aim, ribbon_angle, reference, grip_fraction):
    width, height = size
    y, x = np.indices((height,width),dtype=np.float32)
    a = np.array((np.cos(aim),np.sin(aim)))
    axis = -a
    cross = np.array((-axis[1],axis[0]))
    length = STANDING_SPEAR_LENGTH
    # Near-midpoint grip lets the long weapon point down without striking the
    # floor, while keeping the hand absolutely fixed on each painted pose.
    tip_span = length*grip_fraction
    dx = (x-grip[0])*RUN_ART_SCALE[0]
    dy = (y-grip[1])*RUN_ART_SCALE[1]
    u = dx*axis[0]+dy*axis[1]+tip_span
    v = dx*cross[0]+dy*cross[1]
    ray = IDLE_SPEAR_BUTT-IDLE_SPEAR_TIP
    ray_length = np.linalg.norm(ray)
    source_axis = ray/ray_length
    source_cross = np.array((-source_axis[1],source_axis[0]))
    body, ribbon, reference_length = reference
    draw = (u>-2.5) & (u<length+2.5) & (np.abs(v)<18.0)
    span_u = u[draw]*ray_length/length
    span_v = v[draw]/np.linalg.norm(source_cross*IDLE_ART_SCALE)
    plain_shaft = 82.0+4.0*(1.0+np.sin((span_u-77.0)/9.0))
    src_u = np.where((span_u<78.0)|(span_u>ray_length-33.0),span_u,plain_shaft)
    keep = np.abs(span_v)<np.where(span_u<66.0,13.5,5.0)
    source_xy = IDLE_SPEAR_TIP + src_u[:,None]*source_axis + span_v[:,None]*source_cross
    shaft = np.zeros((height,width,4),dtype=np.float32)
    shaft[draw] = sample_rgba(body,source_xy[:,1],source_xy[:,0])*keep[:,None]

    # The ribbon hangs from the collar and trails the runner, not from the
    # removed position. Its knot is always under the same piece of shaft.
    attach = axis*(59.0-tip_span)
    oscillation = np.deg2rad(ribbon_angle)
    c, s = np.cos(oscillation), np.sin(oscillation)
    rx, ry = dx-attach[0], dy-attach[1]
    around = rx*rx+ry*ry<44.0*44.0
    fx = 244.0+(rx[around]*c+ry[around]*s)/(IDLE_ART_SCALE[0]*.88)
    fy = 81.0+(-rx[around]*s+ry[around]*c)/(IDLE_ART_SCALE[1]*.88)
    decoration = sample_rgba(ribbon,fy,fx)
    shaft_layer = shaft.copy()
    shaft_layer[around] += decoration*(1.0-shaft[around,3:])

    # Measure actual raster endpoints, not just the computed shaft vector.
    alpha = shaft[...,3]>.25
    observed_tip = np.min(u[alpha & (np.abs(u)<8.0) & (np.abs(v)<6.0)])
    observed_butt = np.max(u[alpha & (np.abs(u-length)<8.0) & (np.abs(v)<6.0)])
    actual_length = observed_butt-observed_tip
    assert abs(actual_length-reference_length)<1.8, (actual_length,reference_length)
    sections = np.floor(u[(shaft[...,3]>.10) & (np.abs(v)<6.0)]).astype(int)
    assert np.max(np.diff(np.unique(sections)))<=2, "Broken shaft"
    lo, hi = np.argwhere(shaft_layer[...,3]>.06).min(axis=0), np.argwhere(shaft_layer[...,3]>.06).max(axis=0)
    assert lo[0]>=5 and lo[1]>=5 and hi[0]<height-5 and hi[1]<width-5, "Clipped weapon"
    tip = grip+a*tip_span/RUN_ART_SCALE
    print(f"weapon {actual_length:.2f}px, blade floor clearance {(FLOOR+TOP_PAD-tip[1])*RUN_ART_SCALE[1]:.2f}px")
    return shaft_layer, tip


def smoothstep(value, low, high):
    t = np.clip((value-low)/(high-low),0.0,1.0)
    return t*t*(3.0-2.0*t)


def register_spear(frame,old_weapon,grip,offset,factor,angle,ribbon_angle,blade_extent,reference,grip_fraction=.49,draw_grip=None):
    """Replace the flattened short spear, pinning the hand and full-body cel."""
    original = np.asarray(frame)
    height, width = original.shape[:2]
    grip = np.asarray(grip)*factor+offset
    tip, butt = np.asarray(old_weapon)*factor+offset
    direction = butt-tip
    length = np.linalg.norm(direction)
    axis = direction/length
    cross = np.array((-axis[1],axis[0]))
    y, x = np.indices((height,width),dtype=np.float32)
    u = (x-tip[0])*axis[0]+(y-tip[1])*axis[1]
    v = (x-tip[0])*cross[0]+(y-tip[1])*cross[1]
    grip_u = np.dot(grip-tip,axis)
    radius = np.where(u<blade_extent,19.0,np.where(u<grip_u-14.0,7.8,5.7))
    old = (u>=-6.0) & (u<=length+8.0) & (np.abs(v)<=radius)
    blade, stripes = old & (u<blade_extent), old & (u>=blade_extent)
    raw = original.astype(np.float32)/255.0
    raw[..., :3] *= raw[..., 3:]
    clean = raw.copy()
    clean[blade] = 0.0
    # Only where the old narrow shaft obscured the coat, reconstruct the
    # strip using nearby fabric. The open-air shaft and blade simply clear.
    yc = tip[1]+axis[1]*u[stripes]
    xc = tip[0]+axis[0]*u[stripes]
    far = radius[stripes]+2.1
    side_a = sample_rgba(raw,yc-cross[1]*far,xc-cross[0]*far)
    side_b = sample_rgba(raw,yc+cross[1]*far,xc+cross[0]*far)
    mix = (v[stripes]/far*.5+.5).clip(0,1)[:,None]
    patch = side_a*(1.0-mix)+side_b*mix
    patch[np.maximum(side_a[:,3],side_b[:,3])<.22] = 0.0
    clean[stripes] = patch

    # Small disconnected fragments here are removed lance/tassel remnants,
    # not player art. Leave painted lower leg pixels untouched.
    labels,count = ndimage.label(clean[...,3]>.22)
    if count:
        areas = np.bincount(labels.ravel())
        areas[0] = 0
        major = ndimage.binary_dilation(labels==np.argmax(areas),iterations=2)
        possible_remnant = (y<TOP_PAD+SAFE_TOP+22.0) & (u>=-12.0) & (u<=length+20.0)
        clean[possible_remnant & ~major] = 0.0
    assert np.array_equal(clean[TOP_PAD+SAFE_TOP+27:],raw[TOP_PAD+SAFE_TOP+27:]), "Unrelated lower-body change"

    # For inbetweens, move the local cuff with the grip. Re-render the rigid
    # shaft at that point rather than warping or blending the spear silhouette.
    if draw_grip is not None:
        movement = draw_grip - grip
        weight = (1.0-smoothstep(np.hypot(x-draw_grip[0],y-draw_grip[1]),8.0,39.0))
        clean = sample_rgba(clean,y-movement[1]*weight,x-movement[0]*weight)
        grip = draw_grip
    else:
        movement = (0.0,0.0)

    spear, new_tip = paint_weapon(frame.size,grip,np.deg2rad(angle),ribbon_angle,reference,grip_fraction)
    if angle==RUN_ANGLE:
        assert FLOOR+TOP_PAD-new_tip[1]>=6.0, "Point intersects the ground"
    draw = spear + clean*(1.0-spear[...,3:])
    # Original cuff and fingers in front again, with no shifted hand anchor.
    grip_mask = np.exp(-((x-grip[0])**2/4.5**2+(y-grip[1]+1.0)**2/4.2**2)**2)
    hand = (sample_rgba(raw,y-movement[1],x-movement[0]) if draw_grip is not None else raw)*grip_mask[...,None]
    draw = hand+draw*(1.0-hand[...,3:])
    draw[..., :3] /= np.maximum(draw[...,3:],1.0/255.0)
    return Image.fromarray(np.uint8(np.clip(draw*255+.5,0,255)))


def save(name, frames, cols=4):
    rows = (len(frames) + cols - 1) // cols
    width, height = frames[0].size
    atlas = Image.new("RGBA", (width * cols, height * rows))
    for i, frame in enumerate(frames):
        assert frame.size == (width, height)
        atlas.paste(frame, (i % cols * width, i // cols * height))
    atlas.save(ROOT / f"assets/motion/{name}.webp", quality=94, method=6, exact=True)


def lower_intermediate(frame, current, target):
    # Intermediates are full opaque silhouettes, never a crossfade. Only cloth
    # and leg pixels below the grip region move; the entire hand/weapon art is
    # bit-identical to the chosen key on these additional exposures.
    keep = (current[:, 1] > SAFE_TOP + 6) & (target[:, 1] > SAFE_TOP + 6)
    current, target = current[keep], target[keep]
    frozen = np.array(
        [(x, SAFE_TOP) for x in range(25, 410, 35)]
        + [(x, y) for x in (30, 94, 373, 412) for y in (176, 224, 254)]
        + [(117, 159), (152, 156), (168, 168), (215, 147)],
        dtype=np.float32,
    )
    controls = np.concatenate((target, frozen))
    offsets = np.concatenate((current-target, np.zeros_like(frozen)))
    rb = RBFInterpolator(controls, offsets, kernel="thin_plate_spline", smoothing=1.0)
    mask = Y > SAFE_TOP
    d = rb(np.stack([X[mask], Y[mask]], axis=-1))
    soften = np.clip((Y[mask]-SAFE_TOP)/14,0,1)
    sx = X.copy()
    sy = Y.copy()
    sx[mask] += d[:,0] * soften
    sy[mask] += d[:,1] * soften
    raw = np.asarray(frame).astype(np.float32)/255.0
    raw[..., :3] *= raw[..., 3:]
    out = np.stack([ndimage.map_coordinates(raw[..., k], (sy, sx), order=1, mode="constant") for k in range(4)], axis=-1)
    out[..., :3] /= np.maximum(1.0/255.0, out[..., 3:])
    arr = np.uint8(np.clip(out * 255 + .5, 0, 255))
    arr[:SAFE_TOP,:,:] = np.asarray(frame)[:SAFE_TOP,:,:]
    return Image.fromarray(arr)


def iterate_sheet(path, cols, rows):
    a = Image.open(path).convert("RGBA")
    for i in range(cols * rows):
        x, y = i % cols, i // cols
        yield a.crop((x*a.width//cols, y*a.height//rows, (x+1)*a.width//cols, (y+1)*a.height//rows))


def build_run(reference):
    keys, points, offsets, grips = [], [], [], []
    for i, frame in enumerate(iterate_sheet(SOURCE, 4, 3)):
        key, position = register(frame, HIPS[i], FLOORS[i])
        keys.append(key)
        offsets.append(np.array(position)+(LEFT_PAD,TOP_PAD))
        points.append(np.array(FEET[i], dtype=np.float32) * FACTOR + position)
        grips.append(np.array(RUN_GRIP[i]) * FACTOR + offsets[-1])
    packed, registration = [], []
    for i in range(len(keys)):
        j = (i + 1) % len(keys)
        exposures = 2 * (EXTRA[i] + 1)
        for k in range(exposures):
            t = k / exposures
            target = points[i] * (1-t) + points[j] * t
            base = i if t <= .5 else j
            body = keys[i] if k == 0 else lower_intermediate(keys[base], points[base], target)
            packed.append(register_spear(
                add_padding(body),RUN_WEAPON[base],RUN_GRIP[base],offsets[base],FACTOR,
                RUN_ANGLE,58.0+3.0*np.sin((i+t)*np.pi/6),52.0,reference,
                draw_grip=grips[i]*(1-t)+grips[j]*t if k else None,
            ))
            registration.append((i+t, tuple(np.round(target[2], 2)), tuple(np.round(target[5], 2))))
    assert len(packed) == 48
    save("run_polearm", packed, cols=6)
    for i, row in enumerate(registration):
        print(i, row)
    for phase, group in enumerate([registration[:24], registration[24:]]):
        p0 = group[0][phase+1][0]
        steps = [round(float(p0 - row[phase+1][0]) * 208 / 256 * .89, 2)
                 for row in group if row[0] <= 4+6*phase]
        print("registered stance sites", steps)


def build_entry(path, poses, reference):
    # Per-cel registration has the same landmarks as the already-packed loop.
    out = []
    for i, (frame, (hip,floor,factor)) in enumerate(zip(iterate_sheet(path,2,2),poses,strict=True)):
        wide, offset = register(frame,hip,floor,factor,wide=True)
        out.append(register_spear(
            wide,ENTRY_WEAPON[i],ENTRY_GRIP[i],np.array(offset),factor,
            ENTRY_ANGLES[i],17.0+12.0*i,ENTRY_BLADE_EXTENTS[i],reference,ENTRY_GRIP_FRACTIONS[i],
        ))
    save("run_polearm_entry", out)


if __name__ == "__main__":
    reference = standing_weapon()
    build_run(reference)
    build_entry(ENTRY_SOURCE, ENTRY_POSES, reference)
