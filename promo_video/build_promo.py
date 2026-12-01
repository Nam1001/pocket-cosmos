"""Build 9:16 vertical and 16:9 landscape promo trailers combining Wan2.1 AI clips + real M21 gameplay."""

import math
import os
import shutil
import struct
import subprocess
import wave
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter, ImageFont

OUT = Path(__file__).resolve().parent
PROJ = OUT.parent
FFMPEG = os.environ.get("FFMPEG") or shutil.which("ffmpeg") or "ffmpeg"
WORK = OUT / "work"
WAN_DIR = OUT / "kaggle_logs_v2"
WORK.mkdir(parents=True, exist_ok=True)

RAW_VIDEO = OUT / "raw" / "pc_promo_raw.mp4"
WAN_CLIP2 = WAN_DIR / "clip2_earth_merge.mp4"
WAN_CLIP3 = WAN_DIR / "clip3_galaxy_finale.mp4"
FEATURE_IMG = PROJ / "assets" / "store" / "pocket_cosmos_feature_graphic_1796061381085.jpg"
ICON_IMG = PROJ / "icon.png"

FONT_BOLD = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
FONT_REG = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"


def generate_cosmic_bgm(wav_path: Path, duration: float = 19.5, sr: int = 44100) -> None:
    """Synthesize an upbeat 128-BPM cosmic synth arpeggio + bass + transition hits."""
    n_samples = int(duration * sr)
    bpm = 128.0
    beat_sec = 60.0 / bpm
    step_sec = beat_sec / 2.0

    arp_freqs = [
        261.63, 311.13, 392.00, 523.25, 392.00, 311.13, 466.16, 523.25,
        233.08, 293.66, 349.23, 466.16, 349.23, 293.66, 392.00, 466.16,
        207.65, 261.63, 311.13, 392.00, 311.13, 261.63, 392.00, 523.25,
        196.00, 246.94, 293.66, 392.00, 293.66, 392.00, 493.88, 587.33,
    ]
    bass_freqs = [65.41, 58.27, 51.91, 49.00]
    hit_times = [0.0, 2.5, 4.5, 9.5, 14.0, 16.5]

    buf = bytearray()
    for i in range(n_samples):
        t = i / sr
        step_idx = int(t / step_sec)
        step_t = t - step_idx * step_sec
        bar_idx = (step_idx // 8) % len(bass_freqs)

        f_arp = arp_freqs[step_idx % len(arp_freqs)]
        env_arp = math.exp(-step_t * 11.0) * (1.0 - math.exp(-step_t * 180.0))
        arp = (
            0.55 * math.sin(2 * math.pi * f_arp * t)
            + 0.25 * math.sin(4 * math.pi * f_arp * t)
            + 0.12 * math.sin(6 * math.pi * f_arp * t)
        ) * env_arp

        beat_t = t % beat_sec
        f_bass = bass_freqs[bar_idx]
        env_bass = math.exp(-beat_t * 4.5) * (1.0 - math.exp(-beat_t * 120.0))
        bass = (
            0.75 * math.sin(2 * math.pi * f_bass * t)
            + 0.25 * math.sin(4 * math.pi * f_bass * t)
        ) * env_bass

        pad = 0.12 * math.sin(2 * math.pi * (f_bass * 4.0) * t)

        hit = 0.0
        for ht in hit_times:
            dt = t - ht
            if 0.0 <= dt < 0.45:
                hit += 0.35 * math.exp(-dt * 9.0) * math.sin(2 * math.pi * (523.25 + 260.0 * math.exp(-dt * 12.0)) * dt)

        fade = 1.0
        if t < 0.25:
            fade = t / 0.25
        elif t > duration - 0.6:
            fade = max(0.0, (duration - t) / 0.6)

        mix = (0.36 * arp + 0.38 * bass + 0.14 * pad + hit) * fade
        sample = max(-0.95, min(0.95, mix))
        val = int(sample * 32767)
        buf.extend(struct.pack("<hh", val, val))

    with wave.open(str(wav_path), "wb") as wf:
        wf.setnchannels(2)
        wf.setsampwidth(2)
        wf.setframerate(sr)
        wf.writeframes(bytes(buf))


def draw_pill_banner(size: tuple[int, int], title: str, subtitle: str, y_center: int) -> Image.Image:
    """Create a transparent RGBA overlay with a glowing cosmic pill banner."""
    w, h = size
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)

    f_title = ImageFont.truetype(FONT_BOLD, 46 if w >= 1080 else 36)
    f_sub = ImageFont.truetype(FONT_REG, 26 if w >= 1080 else 22)

    tb = draw.textbbox((0, 0), title, font=f_title)
    sb = draw.textbbox((0, 0), subtitle, font=f_sub)
    tw, th = tb[2] - tb[0], tb[3] - tb[1]
    sw, sh = sb[2] - sb[0], sb[3] - sb[1]

    box_w = max(tw, sw) + 96
    box_h = th + sh + 52
    x0 = (w - box_w) // 2
    y0 = y_center - box_h // 2
    x1 = x0 + box_w
    y1 = y0 + box_h

    glow = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    gdraw = ImageDraw.Draw(glow)
    gdraw.rounded_rectangle([x0 - 4, y0 - 4, x1 + 4, y1 + 4], radius=34, outline=(56, 189, 248, 210), width=8)
    glow = glow.filter(ImageFilter.GaussianBlur(8))
    img = Image.alpha_composite(img, glow)
    draw = ImageDraw.Draw(img)

    draw.rounded_rectangle([x0, y0, x1, y1], radius=30, fill=(10, 16, 38, 225), outline=(56, 189, 248, 255), width=4)
    draw.text(((w - tw) // 2, y0 + 18), title, font=f_title, fill=(255, 255, 255, 255))
    draw.text(((w - sw) // 2, y0 + 28 + th), subtitle, font=f_sub, fill=(125, 211, 252, 255))
    return img


def make_outro_card(size: tuple[int, int]) -> Image.Image:
    """Create the final Pocket Cosmos CTA card."""
    w, h = size
    bg = Image.new("RGB", (w, h), (9, 13, 30))
    draw = ImageDraw.Draw(bg)
    for r in range(max(w, h) // 2, 0, -12):
        ratio = r / (max(w, h) / 2)
        c = (
            int(28 * (1 - ratio) + 9 * ratio),
            int(24 * (1 - ratio) + 13 * ratio),
            int(72 * (1 - ratio) + 30 * ratio),
        )
        draw.ellipse([w // 2 - r, h // 2 - r, w // 2 + r, h // 2 + r], fill=c)

    bg_rgba = bg.convert("RGBA")
    icon = Image.open(ICON_IMG).convert("RGBA")
    icon_sz = 340 if h > w else 300
    icon = icon.resize((icon_sz, icon_sz), Image.Resampling.LANCZOS)

    mask = Image.new("L", (icon_sz, icon_sz), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, icon_sz, icon_sz], radius=64, fill=255)
    icon_rounded = Image.new("RGBA", (icon_sz, icon_sz), (0, 0, 0, 0))
    icon_rounded.paste(icon, (0, 0), mask)

    ix = (w - icon_sz) // 2
    iy = int(h * 0.20) if h > w else int(h * 0.14)
    bg_rgba.paste(icon_rounded, (ix, iy), icon_rounded)

    draw = ImageDraw.Draw(bg_rgba)
    f_big = ImageFont.truetype(FONT_BOLD, 78 if h > w else 72)
    f_sub = ImageFont.truetype(FONT_REG, 36 if h > w else 34)
    f_cta = ImageFont.truetype(FONT_BOLD, 38 if h > w else 34)

    t1 = "POCKET COSMOS"
    b1 = draw.textbbox((0, 0), t1, font=f_big)
    t1w = b1[2] - b1[0]
    y_t1 = iy + icon_sz + 48
    draw.text(((w - t1w) // 2, y_t1), t1, font=f_big, fill=(255, 255, 255, 255))

    t2 = "Drop • Merge • Discover"
    b2 = draw.textbbox((0, 0), t2, font=f_sub)
    t2w = b2[2] - b2[0]
    y_t2 = y_t1 + 98
    draw.text(((w - t2w) // 2, y_t2), t2, font=f_sub, fill=(147, 197, 253, 255))

    cta = "FREE ON GOOGLE PLAY"
    bc = draw.textbbox((0, 0), cta, font=f_cta)
    cw, ch = bc[2] - bc[0], bc[3] - bc[1]
    pad_x, pad_y = 56, 26
    cx0 = (w - cw) // 2 - pad_x
    cy0 = y_t2 + 78
    cx1 = cx0 + cw + 2 * pad_x
    cy1 = cy0 + ch + 2 * pad_y
    draw.rounded_rectangle([cx0, cy0, cx1, cy1], radius=36, fill=(14, 165, 233, 255), outline=(186, 230, 253, 255), width=4)
    draw.text(((w - cw) // 2, cy0 + pad_y - 4), cta, font=f_cta, fill=(255, 255, 255, 255))

    return bg_rgba.convert("RGB")


def make_intro_bg(size: tuple[int, int]) -> Image.Image:
    """Fit feature graphic cleanly into target aspect ratio."""
    w, h = size
    feat = Image.open(FEATURE_IMG).convert("RGB")
    fw, fh = feat.size
    if w > h:
        scale = max(w / fw, h / fh)
        nw, nh = int(fw * scale), int(fh * scale)
        r = feat.resize((nw, nh), Image.Resampling.LANCZOS)
        x0 = (nw - w) // 2
        y0 = (nh - h) // 2
        return r.crop((x0, y0, x0 + w, y0 + h))
    else:
        bg = feat.resize((w, h), Image.Resampling.LANCZOS).filter(ImageFilter.GaussianBlur(28))
        bg = Image.eval(bg, lambda p: int(p * 0.45))
        scale = (w - 60) / fw
        nw, nh = int(fw * scale), int(fh * scale)
        fg = feat.resize((nw, nh), Image.Resampling.LANCZOS)
        bg.paste(fg, ((w - nw) // 2, (h - nh) // 2))
        return bg


def build_variant(name: str, size: tuple[int, int], bgm_wav: Path, out_mp4: Path) -> None:
    w, h = size
    intro_img = WORK / f"{name}_intro.png"
    outro_img = WORK / f"{name}_outro.png"
    banner_hook = WORK / f"{name}_bh.png"
    banner1_img = WORK / f"{name}_b1.png"
    banner2_img = WORK / f"{name}_b2.png"
    banner3_img = WORK / f"{name}_b3.png"

    make_intro_bg(size).save(intro_img)
    make_outro_card(size).save(outro_img)
    y_b = int(h * 0.13) if h > w else int(h * 0.12)
    draw_pill_banner(size, "MERGE PLANETS!", "Create Earth & Beyond", y_center=y_b).save(banner_hook)
    draw_pill_banner(size, "DROP • MERGE • DISCOVER", "Satisfying Cosmic Physics", y_center=y_b).save(banner1_img)
    draw_pill_banner(size, "50 STAGES • 10 SECTORS", "Meteor Hurdles & Sweep Power-Ups", y_center=y_b).save(banner2_img)
    draw_pill_banner(size, "UNLOCK THE GALAXY", "Endless Mode & Daily Challenges", y_center=y_b).save(banner3_img)

    if h > w:
        game_scale = f"scale={w}:{h}:force_original_aspect_ratio=increase,crop={w}:{h}"
        wan_scale = f"scale={w}:{h}:force_original_aspect_ratio=increase,crop={w}:{h}"
    else:
        game_scale = (
            f"split[bg][fg];"
            f"[bg]scale={w}:{h}:force_original_aspect_ratio=increase,crop={w}:{h},boxblur=22:2,eq=brightness=-0.18[b];"
            f"[fg]scale=-2:{h - 60}[f];"
            f"[b][f]overlay=(W-w)/2:(H-h)/2"
        )
        wan_scale = f"scale={w}:{h}:force_original_aspect_ratio=increase,crop={w}:{h}"

    # Timeline (19.5s total):
    # 0.0 - 2.5s: Wan2.1 Clip 2 (Earth merge burst) + "MERGE PLANETS!"
    # 2.5 - 4.5s: Feature Graphic zoom-in
    # 4.5 - 14.0s: Live M21 Stage 4 gameplay (1.45x) with B1 & B2 callouts
    # 14.0 - 16.5s: Wan2.1 Clip 3 (Galaxy finale) + "UNLOCK THE GALAXY"
    # 16.5 - 19.5s: Outro CTA card
    fc = (
        f"[0:v]fps=30,{wan_scale},trim=duration=2.5,setpts=PTS-STARTPTS[w1_base];"
        f"[w1_base][5:v]overlay=0:0[v_w1];"
        f"[1:v]scale={int(w*1.12)}:{int(h*1.12)},zoompan=z='min(zoom+0.002,1.10)':d=60:x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':s={w}x{h}:fps=30,setpts=PTS-STARTPTS[v_intro];"
        f"[2:v]setpts=PTS/1.45,fps=30,{game_scale},trim=duration=9.5,setpts=PTS-STARTPTS[g_base];"
        f"[g_base][6:v]overlay=0:0:enable='between(t,0.1,4.8)'[g_b1];"
        f"[g_b1][7:v]overlay=0:0:enable='between(t,5.0,9.4)'[v_game];"
        f"[3:v]fps=30,{wan_scale},trim=duration=2.5,setpts=PTS-STARTPTS[w2_base];"
        f"[w2_base][8:v]overlay=0:0[v_w2];"
        f"[4:v]scale={w}:{h},fps=30,trim=duration=3.0,setpts=PTS-STARTPTS[v_outro];"
        f"[v_w1][v_intro][v_game][v_w2][v_outro]concat=n=5:v=1:a=0,format=yuv420p[vout]"
    )

    cmd = [
        FFMPEG, "-y",
        "-i", str(WAN_CLIP2),
        "-i", str(intro_img),
        "-i", str(RAW_VIDEO),
        "-i", str(WAN_CLIP3),
        "-loop", "1", "-t", "3.0", "-i", str(outro_img),
        "-loop", "1", "-t", "2.5", "-i", str(banner_hook),
        "-loop", "1", "-t", "9.5", "-i", str(banner1_img),
        "-loop", "1", "-t", "9.5", "-i", str(banner2_img),
        "-loop", "1", "-t", "2.5", "-i", str(banner3_img),
        "-i", str(bgm_wav),
        "-filter_complex", fc,
        "-map", "[vout]",
        "-map", "9:a",
        "-c:v", "libx264", "-preset", "medium", "-crf", "20",
        "-c:a", "aac", "-b:a", "192k",
        "-shortest",
        str(out_mp4),
    ]
    print("Rendering", out_mp4.name, "...")
    subprocess.run(cmd, check=True)


def main() -> None:
    bgm = WORK / "promo_bgm_19s.wav"
    generate_cosmic_bgm(bgm, duration=19.5)
    build_variant("vertical", (1080, 1920), bgm, OUT / "pocket_cosmos_promo_vertical_9x16.mp4")
    build_variant("landscape", (1920, 1080), bgm, OUT / "pocket_cosmos_promo_landscape_16x9.mp4")
    print("ALL WAN2.1 + GAMEPLAY PROMO VIDEOS BUILT!")


if __name__ == "__main__":
    main()
