#!/usr/bin/env python3
"""
Pocket Cosmos — Cinematic Pixar-3D Promo Video Builder
Builds 9:16 (1080x1920) and 16:9 (1920x1080) variants from 4 still images.
No gameplay footage. Pure cinematic Pixar-style living planets.
"""

import os, sys, math, struct, wave, subprocess, shutil, textwrap
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter

# ─── Paths ────────────────────────────────────────────────────────────────────
OUTDIR  = os.path.dirname(os.path.abspath(__file__))
PROJ    = os.path.dirname(OUTDIR)
FFMPEG  = os.environ.get("FFMPEG") or shutil.which("ffmpeg") or "ffmpeg"
BRAIN   = os.path.join(PROJ, "assets", "promo_scenes")
ICON    = os.path.join(PROJ, "icon.png")
WORKDIR = os.path.join(OUTDIR, "work_cinematic")
FONT_B  = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
FONT_R  = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"

SCENES = [
    os.path.join(BRAIN, "sun_ice_planet_merge_1796070614964.jpg"),
    os.path.join(BRAIN, "cosmic_planet_orbs_chamber_1796070620313.jpg"),
    os.path.join(BRAIN, "cosmic_merge_earth_pixar_still_1796070628780.jpg"),
    os.path.join(BRAIN, "cosmic_galaxy_singularity_finale_1796070631516.jpg"),
]

os.makedirs(WORKDIR, exist_ok=True)

FPS        = 30
FADE_DUR   = 0.6          # xfade crossfade seconds
TOTAL_DUR  = 23.0

# Scene timing (seconds): [start, end]  — 4 scenes + outro
SCENE_TIMES = [
    (0.0,  5.5),   # Scene 1 — Sun + Ice planet
    (5.5,  11.0),  # Scene 2 — Cosmic orbs chamber
    (11.0, 17.0),  # Scene 3 — Earth merge burst
    (17.0, 20.5),  # Scene 4 — Galaxy finale
    (20.5, 23.0),  # Outro CTA card
]

# ─── Helpers ──────────────────────────────────────────────────────────────────

def load_font(path, size):
    try:
        return ImageFont.truetype(path, size)
    except:
        return ImageFont.load_default()

def pill_banner(text, sub=None, w=1080, accent=(92, 220, 255)):
    """Return RGBA PIL image of a glowing pill text banner."""
    fnt_main = load_font(FONT_B, 68)
    fnt_sub  = load_font(FONT_R, 42)
    pad = 36
    # measure
    tmp = Image.new("RGBA", (1, 1))
    td  = ImageDraw.Draw(tmp)
    bb  = td.textbbox((0, 0), text, font=fnt_main)
    tw, th = bb[2]-bb[0], bb[3]-bb[1]
    bw = tw + pad*2
    bh = th + pad*2 + (fnt_sub.size + 12 if sub else 0)
    bw = max(bw, 400)
    img = Image.new("RGBA", (bw, bh), (0, 0, 0, 0))
    d   = ImageDraw.Draw(img)
    # glow rect
    for i in range(12, 0, -1):
        a = int(120 * i / 12)
        d.rounded_rectangle([i, i, bw-i, bh-i], radius=bh//2,
                             fill=(accent[0], accent[1], accent[2], a))
    # dark pill bg
    d.rounded_rectangle([8, 8, bw-8, bh-8], radius=bh//2,
                        fill=(10, 5, 30, 210))
    # main text
    tx = (bw - tw) // 2
    ty = (th + pad*2 - th) // 2 if not sub else pad//2
    d.text((tx+2, ty+2), text, font=fnt_main, fill=(0,0,0,120))
    d.text((tx, ty), text, font=fnt_main, fill=(255, 255, 255, 255))
    # sub text
    if sub:
        sb = td.textbbox((0,0), sub, font=fnt_sub)
        sw = sb[2]-sb[0]
        sx = (bw - sw) // 2
        sy = ty + th + 10
        d.text((sx, sy), sub, font=fnt_sub,
               fill=(accent[0], accent[1], accent[2], 220))
    return img

def composite_banner(base_img, banner, position="bottom"):
    """Paste banner onto base_img RGBA with alpha blend."""
    bw, bh = banner.size
    iw, ih = base_img.size
    if position == "bottom":
        x = (iw - bw) // 2
        y = ih - bh - 80
    elif position == "top":
        x = (iw - bw) // 2
        y = 60
    else:
        x = (iw - bw) // 2
        y = (ih - bh) // 2
    base_img.paste(banner, (x, y), banner)
    return base_img

def make_outro_card(w, h):
    """Generate a cinematic outro CTA card as RGBA PIL Image."""
    img = Image.new("RGBA", (w, h), (0, 0, 0, 255))
    d   = ImageDraw.Draw(img)
    # deep space gradient bg
    for y in range(h):
        ratio = y / h
        r = int(0  + ratio * 5)
        g = int(0  + ratio * 10)
        b = int(20 + ratio * 40)
        d.line([(0, y), (w, y)], fill=(r, g, b, 255))

    # star field
    rng = np.random.default_rng(42)
    for _ in range(350):
        sx = int(rng.integers(0, w))
        sy = int(rng.integers(0, h))
        sr = float(rng.uniform(1, 3))
        sa = int(rng.uniform(100, 255))
        d.ellipse([sx-sr, sy-sr, sx+sr, sy+sr], fill=(255,255,255,sa))

    # concentric cosmic rings
    cx, cy = w//2, h//2 - (h//8 if h > w else 0)
    for ri in range(5, 0, -1):
        rad = 60 + ri * 50
        alpha = int(40 / ri)
        d.ellipse([cx-rad, cy-rad, cx+rad, cy+rad],
                  outline=(92, 220, 255, alpha), width=2)

    # app icon
    try:
        icon = Image.open(ICON).convert("RGBA")
        icon_size = min(w, h) // 4
        icon = icon.resize((icon_size, icon_size), Image.LANCZOS)
        # glowing ring behind icon
        glow = Image.new("RGBA", (icon_size+40, icon_size+40), (0,0,0,0))
        gd   = ImageDraw.Draw(glow)
        for gi in range(20, 0, -1):
            a = int(80 * gi / 20)
            gd.ellipse([gi, gi, icon_size+40-gi, icon_size+40-gi],
                       outline=(92,220,255,a), width=3)
        gx = cx - (icon_size+40)//2
        gy = cy - (icon_size+40)//2 - icon_size//3
        img.paste(glow, (gx, gy), glow)
        ix = cx - icon_size//2
        iy = cy - icon_size//2 - icon_size//3
        img.paste(icon, (ix, iy), icon)
    except Exception as e:
        print(f"  [warn] icon load failed: {e}")

    # title
    fnt_title = load_font(FONT_B, max(72, w//14))
    fnt_tag   = load_font(FONT_R, max(36, w//28))
    fnt_cta   = load_font(FONT_B, max(44, w//22))

    title = "POCKET COSMOS"
    tb = ImageDraw.Draw(img).textbbox((0,0), title, font=fnt_title)
    tw = tb[2]-tb[0]
    tx = (w - tw)//2
    ty = cy + min(w,h)//6
    # shadow
    d.text((tx+3, ty+3), title, font=fnt_title, fill=(0,0,0,160))
    # gradient text (approximate with two colors)
    d.text((tx, ty), title, font=fnt_title, fill=(255, 255, 255, 255))

    # tagline
    tag = "Drop  •  Merge  •  Discover"
    tb2 = d.textbbox((0,0), tag, font=fnt_tag)
    tw2 = tb2[2]-tb2[0]
    tx2 = (w - tw2)//2
    ty2 = ty + (tb[3]-tb[1]) + 18
    d.text((tx2, ty2), tag, font=fnt_tag, fill=(92, 220, 255, 230))

    # CTA button
    cta = "FREE ON GOOGLE PLAY"
    cb  = d.textbbox((0,0), cta, font=fnt_cta)
    cw  = cb[2]-cb[0]
    ch  = cb[3]-cb[1]
    btn_pad = 28
    bx1 = (w - cw - btn_pad*2)//2
    by1 = ty2 + (tb2[3]-tb2[1]) + 48
    bx2 = bx1 + cw + btn_pad*2
    by2 = by1 + ch + btn_pad
    # teal button bg
    d.rounded_rectangle([bx1, by1, bx2, by2], radius=ch//2,
                        fill=(0, 190, 150, 240))
    d.text((bx1+btn_pad, by1+btn_pad//2), cta, font=fnt_cta,
           fill=(255,255,255,255))

    return img


# ─── Audio: cosmic synth BGM ──────────────────────────────────────────────────

def generate_cosmic_bgm(duration=23.0, sr=44100):
    """Generate a lush cosmic synth track as WAV bytes."""
    t  = np.linspace(0, duration, int(sr * duration), endpoint=False)
    # Pad/chord notes (Hz): deep space feel
    notes = [65.4, 98.0, 130.8, 164.8, 196.0, 246.9]  # C2 G2 C3 E3 G3 B3

    signal = np.zeros_like(t)
    for i, freq in enumerate(notes):
        amp = 0.18 / (i + 1)
        # slow attack per note
        env = np.clip(t / 2.0, 0, 1) * np.clip((duration - t) / 2.0, 0, 1)
        signal += amp * env * np.sin(2 * np.pi * freq * t)
        # add slight vibrato
        vib = 0.03 * np.sin(2 * np.pi * 0.4 * t)
        signal += (amp * 0.3) * env * np.sin(2 * np.pi * freq * (1 + vib) * t)

    # Shimmer high notes
    shimmer_freqs = [523.3, 659.3, 783.9, 1046.5]
    for i, freq in enumerate(shimmer_freqs):
        env = np.clip(t / 3.0, 0, 1) * np.clip((duration - t) / 1.5, 0, 1)
        amp = 0.06 / (i + 1)
        signal += amp * env * np.sin(2 * np.pi * freq * t)

    # Pulse bass
    bass_period = 2.0
    bass_env = np.abs(np.sin(np.pi * t / bass_period))
    signal += 0.12 * bass_env * np.sin(2 * np.pi * 32.7 * t)

    # Fade in/out
    fade_in  = np.clip(t / 1.5, 0, 1)
    fade_out = np.clip((duration - t) / 1.5, 0, 1)
    signal  *= fade_in * fade_out

    # Normalize
    peak = np.max(np.abs(signal))
    if peak > 0:
        signal = signal / peak * 0.85

    return (signal * 32767).astype(np.int16)


def write_wav(path, samples, sr=44100):
    with wave.open(path, 'w') as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(sr)
        wf.writeframes(samples.tobytes())
    print(f"  [audio] WAV written: {path}")


# ─── Per-scene frame rendering ────────────────────────────────────────────────

SCENE_META = [
    {
        "label": "DROP ANY PLANET",
        "sub":   "Watch them come alive!",
        "accent": (255, 200, 60),   # golden
        "zoom_dir": "in",
        "pan": "right",
    },
    {
        "label": "MERGE TO EVOLVE",
        "sub":   "50 cosmic stages await",
        "accent": (92, 220, 255),   # cyan
        "zoom_dir": "in",
        "pan": "left",
    },
    {
        "label": "BECOME THE SINGULARITY",
        "sub":   "Collect all 10 worlds",
        "accent": (220, 100, 255),  # purple
        "zoom_dir": "in_out",
        "pan": "up",
    },
    {
        "label": "UNLOCK THE GALAXY",
        "sub":   "The cosmos is yours",
        "accent": (100, 255, 180),  # green
        "zoom_dir": "out",
        "pan": "right",
    },
]

def render_scene_frames(scene_idx, img_path, out_dir, W, H):
    """Render all frames for a scene with Ken Burns + banner overlay."""
    meta       = SCENE_META[scene_idx]
    t_start, t_end = SCENE_TIMES[scene_idx]
    n_frames   = int((t_end - t_start) * FPS)
    scene_dur  = t_end - t_start

    src = Image.open(img_path).convert("RGB")
    sw, sh = src.size

    # We work at canvas (W, H) — oversample for Ken Burns
    # Scale source to fill canvas with 15% extra for zoom room
    scale_base = max(W / sw, H / sh) * 1.18
    nw = int(sw * scale_base)
    nh = int(sh * scale_base)
    src_big = src.resize((nw, nh), Image.LANCZOS)

    banner = pill_banner(meta["label"], meta["sub"], W, meta["accent"])
    banner_w, banner_h = banner.size

    frames_dir = os.path.join(out_dir, f"scene{scene_idx:02d}")
    os.makedirs(frames_dir, exist_ok=True)

    for fi in range(n_frames):
        prog = fi / max(n_frames - 1, 1)  # 0.0 → 1.0

        # Ken Burns: zoom factor
        if meta["zoom_dir"] == "in":
            zoom = 1.0 + 0.08 * prog
        elif meta["zoom_dir"] == "out":
            zoom = 1.08 - 0.08 * prog
        else:  # in_out
            zoom = 1.0 + 0.08 * math.sin(math.pi * prog)

        cur_w = int(W * zoom)
        cur_h = int(H * zoom)

        # Pan offset
        if meta["pan"] == "right":
            ox = int((nw - cur_w) * prog * 0.5)
            oy = (nh - cur_h) // 2
        elif meta["pan"] == "left":
            ox = int((nw - cur_w) * (1.0 - prog) * 0.5)
            oy = (nh - cur_h) // 2
        elif meta["pan"] == "up":
            ox = (nw - cur_w) // 2
            oy = int((nh - cur_h) * (1.0 - prog * 0.3))
        else:
            ox = (nw - cur_w) // 2
            oy = (nh - cur_h) // 2

        ox = max(0, min(ox, nw - cur_w))
        oy = max(0, min(oy, nh - cur_h))

        crop = src_big.crop((ox, oy, ox + cur_w, oy + cur_h))
        frame = crop.resize((W, H), Image.LANCZOS).convert("RGBA")

        # Banner fade in/out
        banner_alpha_t = min(prog / 0.25, 1.0) * min((1.0 - prog) / 0.15, 1.0)
        banner_alpha   = max(0.0, min(banner_alpha_t, 1.0))
        if banner_alpha > 0.01:
            b_copy = banner.copy()
            # apply alpha
            r, g, b_ch, a = b_copy.split()
            a_arr = np.array(a) * banner_alpha
            b_copy = Image.merge("RGBA", (r, g, b_ch, Image.fromarray(a_arr.astype(np.uint8))))
            bx = (W - banner_w) // 2
            by = H - banner_h - 100
            frame.paste(b_copy, (bx, by), b_copy)

        # Save frame as JPEG (faster than PNG)
        frame.convert("RGB").save(
            os.path.join(frames_dir, f"frame_{fi:05d}.jpg"), quality=92)

    print(f"  [scene {scene_idx}] rendered {n_frames} frames → {frames_dir}")
    return frames_dir


def render_outro_frames(out_dir, W, H):
    """Render outro CTA card frames."""
    t_start, t_end = SCENE_TIMES[4]
    n_frames = int((t_end - t_start) * FPS)

    frames_dir = os.path.join(out_dir, "scene04_outro")
    os.makedirs(frames_dir, exist_ok=True)

    card = make_outro_card(W, H)

    for fi in range(n_frames):
        prog = fi / max(n_frames - 1, 1)
        # Gentle scale breathe
        zoom = 1.0 + 0.01 * math.sin(math.pi * prog * 2)
        cur_w = int(W * zoom)
        cur_h = int(H * zoom)
        ox = (cur_w - W) // 2
        oy = (cur_h - H) // 2
        frame = card.resize((cur_w, cur_h), Image.LANCZOS)
        frame = frame.crop((ox, oy, ox + W, oy + H)).convert("RGB")
        frame.save(os.path.join(frames_dir, f"frame_{fi:05d}.jpg"), quality=92)

    print(f"  [outro] rendered {n_frames} frames → {frames_dir}")
    return frames_dir


# ─── FFmpeg assembly ──────────────────────────────────────────────────────────

def assemble_video(scene_dirs, audio_path, out_path, W, H):
    """
    Chain scene frame dirs → per-scene clips → xfade-crossfaded final video.
    """
    # Step 1: encode each scene as a raw clip
    clip_paths = []
    for i, frames_dir in enumerate(scene_dirs):
        clip_path = os.path.join(WORKDIR, f"clip_{i:02d}.mp4")
        cmd = [
            FFMPEG, "-y",
            "-framerate", str(FPS),
            "-i", os.path.join(frames_dir, "frame_%05d.jpg"),
            "-c:v", "libx264", "-preset", "fast", "-crf", "18",
            "-pix_fmt", "yuv420p",
            "-vf", f"scale={W}:{H}",
            clip_path
        ]
        r = subprocess.run(cmd, capture_output=True, text=True)
        if r.returncode != 0:
            print(f"  [ERROR] clip {i}: {r.stderr[-500:]}")
        else:
            print(f"  [clip {i}] encoded → {clip_path}")
        clip_paths.append(clip_path)

    # Step 2: xfade chain all clips
    # Build a complex xfade filter chain
    # xfade needs offset = cumulative_duration - fade_duration
    durations = [t[1] - t[0] for t in SCENE_TIMES]

    # Build filter_complex for xfade chaining
    n = len(clip_paths)
    inputs = " ".join(f"-i {p}" for p in clip_paths)

    # We'll use a concat approach with xfade between each pair
    # Build filter_complex string
    xfade_filter = ""
    prev_label = "[0:v]"
    offset = 0.0

    for i in range(1, n):
        offset += durations[i-1] - FADE_DUR
        cur_label = f"[v{i}]" if i < n-1 else "[vout]"
        xfade_filter += (
            f"{prev_label}[{i}:v]xfade=transition=fade:"
            f"duration={FADE_DUR}:offset={offset:.3f}{cur_label};"
        )
        prev_label = cur_label
        offset += FADE_DUR

    xfade_filter = xfade_filter.rstrip(";")

    # Build full ffmpeg command
    cmd_parts = [FFMPEG, "-y"]
    for p in clip_paths:
        cmd_parts += ["-i", p]
    cmd_parts += ["-i", audio_path]
    cmd_parts += [
        "-filter_complex", xfade_filter,
        "-map", "[vout]",
        "-map", f"{n}:a",
        "-c:v", "libx264", "-preset", "medium", "-crf", "17",
        "-pix_fmt", "yuv420p",
        "-c:a", "aac", "-b:a", "192k",
        "-shortest",
        "-movflags", "+faststart",
        out_path
    ]

    print(f"  [ffmpeg] assembling final video…")
    r = subprocess.run(cmd_parts, capture_output=True, text=True)
    if r.returncode != 0:
        print(f"  [ERROR] assembly: {r.stderr[-1000:]}")
        return False
    print(f"  [done] → {out_path}")
    return True


def extract_preview_frames(video_path, out_dir, timestamps):
    """Extract preview frames at given timestamps."""
    os.makedirs(out_dir, exist_ok=True)
    for ts in timestamps:
        out_f = os.path.join(out_dir, f"preview_{ts:.1f}s.jpg")
        cmd = [FFMPEG, "-y", "-ss", str(ts), "-i", video_path,
               "-vframes", "1", "-q:v", "2", out_f]
        subprocess.run(cmd, capture_output=True)
    print(f"  [preview] frames extracted to {out_dir}")


# ─── Main build ───────────────────────────────────────────────────────────────

def build(variant="16x9"):
    if variant == "16x9":
        W, H   = 1920, 1080
        suffix = "landscape_16x9"
    else:  # 9x16
        W, H   = 1080, 1920
        suffix = "vertical_9x16"

    var_dir = os.path.join(WORKDIR, variant)
    os.makedirs(var_dir, exist_ok=True)

    print(f"\n{'='*60}")
    print(f"  Building {variant} ({W}x{H})")
    print(f"{'='*60}")

    # Render scene frames
    scene_dirs = []
    for i, img_path in enumerate(SCENES):
        sd = render_scene_frames(i, img_path, var_dir, W, H)
        scene_dirs.append(sd)

    outro_dir = render_outro_frames(var_dir, W, H)
    scene_dirs.append(outro_dir)

    # Generate audio
    audio_path = os.path.join(WORKDIR, "cosmic_bgm.wav")
    if not os.path.exists(audio_path):
        print("  [audio] generating cosmic BGM…")
        samples = generate_cosmic_bgm(TOTAL_DUR)
        write_wav(audio_path, samples)

    # Assemble
    out_path = os.path.join(OUTDIR, f"pocket_cosmos_promo_{suffix}.mp4")
    ok = assemble_video(scene_dirs, audio_path, out_path, W, H)

    if ok:
        # Extract preview frames
        prev_dir = os.path.join(WORKDIR, f"previews_{variant}")
        extract_preview_frames(out_path, prev_dir, [1.0, 6.5, 12.0, 18.0, 21.5])
        size_mb = os.path.getsize(out_path) / 1024 / 1024
        print(f"\n  ✅ Output: {out_path} ({size_mb:.1f} MB)")
    return ok


if __name__ == "__main__":
    variant = sys.argv[1] if len(sys.argv) > 1 else "16x9"
    ok = build(variant)
    sys.exit(0 if ok else 1)

