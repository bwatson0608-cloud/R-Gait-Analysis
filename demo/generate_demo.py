"""Generate stylised synthetic test videos, not human or clinical gait recordings."""
import csv
import math
import subprocess
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent
WIDTH, HEIGHT, FPS, N_FRAMES = 640, 480, 10, 50
MARKERS = ("hip", "knee", "foot")


def coordinates(frame, condition):
    frequency = {"slow": 0.65, "fast": 1.15}[condition]
    phase = 2 * math.pi * frequency * frame / FPS
    hip = (320 + round(11 * math.sin(phase)), 89 + round(4 * math.cos(phase)))
    knee = (hip[0] + round(45 * math.sin(phase + 0.7)), 230 - round(12 * math.cos(phase)))
    foot = (knee[0] + round(70 * math.sin(phase + 1.5)), 390 - round(27 * max(0, math.sin(phase + 0.6))))
    return hip, knee, foot


def render(points):
    img = Image.new("RGB", (WIDTH, HEIGHT), (18, 25, 34))
    draw = ImageDraw.Draw(img)
    hip, knee, foot = points
    draw.line((20, 436, WIDTH - 20, 436), fill=(73, 86, 98), width=3)
    draw.rounded_rectangle((hip[0]-18, 25, hip[0]+18, hip[1]), radius=9, fill=(100, 112, 126))
    draw.line([hip, knee, foot], fill=(125, 138, 151), width=16, joint="curve")
    draw.line([foot, (foot[0]+28, foot[1]+7)], fill=(125, 138, 151), width=13)
    for x, y in points:
        draw.ellipse((x-5, y-5, x+5, y+5), fill=(255, 255, 255))
    return img


def main():
    rows = []
    for condition in ("slow", "fast"):
        path = ROOT / f"{condition}_walking.mp4"
        cmd = ["ffmpeg", "-hide_banner", "-loglevel", "error", "-y",
               "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{WIDTH}x{HEIGHT}",
               "-r", str(FPS), "-i", "-", "-c:v", "libx264rgb", "-crf", "0",
               "-preset", "fast", "-movflags", "+faststart", str(path)]
        with subprocess.Popen(cmd, stdin=subprocess.PIPE) as proc:
            for i in range(N_FRAMES):
                points = coordinates(i, condition)
                img = render(points)
                if i == 10 and condition == "slow":
                    img.save(ROOT / "example_frame.png")
                proc.stdin.write(img.tobytes())
                row = {"condition": condition, "frame_number": i+1, "time_s": i/FPS}
                for marker, (x, y) in zip(MARKERS, points):
                    # Python pixels are zero-based; R image coordinates are one-based.
                    row.update({f"{marker}_x": x+1, f"{marker}_y": y+1})
                rows.append(row)
            proc.stdin.close()
            if proc.wait() != 0:
                raise RuntimeError("FFmpeg encoding failed")
    with (ROOT / "ground_truth.csv").open("w", newline="") as f:
        writer = csv.DictWriter(f, fieldnames=list(rows[0]))
        writer.writeheader()
        writer.writerows(rows)


if __name__ == "__main__":
    main()
