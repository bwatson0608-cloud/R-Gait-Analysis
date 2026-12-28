"""Independent Python check of the R method on decoded synthetic footage.

This is NOT an execution of the R implementation. It checks that the fixture
has the intended marker positions after encoding and decoding.
"""
import csv
import subprocess
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[1]
WIDTH, HEIGHT, FPS = 640, 480, 10
MARKERS = ("hip", "knee", "foot")


def main():
    with (ROOT / "demo/ground_truth.csv").open(newline="") as f:
        truth = list(csv.DictReader(f))
    summary = []
    all_tracks = []
    for condition in ("slow", "fast"):
        expected = [r for r in truth if r["condition"] == condition]
        video = ROOT / "demo" / f"{condition}_walking.mp4"
        raw = subprocess.check_output(["ffmpeg", "-hide_banner", "-loglevel", "error",
              "-i", str(video), "-vf", f"fps={FPS}", "-f", "rawvideo",
              "-pix_fmt", "rgb24", "-"])
        frames = np.frombuffer(raw, dtype=np.uint8).reshape(-1, HEIGHT, WIDTH, 3)
        assert len(frames) == len(expected)
        errors = {m: [] for m in MARKERS}
        for frame, row in zip(frames, expected):
            gray = frame.mean(axis=2)  # all highest-intensity markers are white
            result = {"condition": condition, "frame_number": row["frame_number"], "time_s": row["time_s"]}
            for marker, (lo, hi) in zip(MARKERS, [(0, 120), (120, 312), (312, 480)]):
                section = gray[lo:hi]
                yy, xx = np.where(section == section.max())
                x, y = xx.mean() + 1, yy.mean() + lo + 1
                errors[marker].append(np.hypot(x-float(row[f"{marker}_x"]), y-float(row[f"{marker}_y"])))
                result.update({f"{marker}_x": x, f"{marker}_y": y})
            all_tracks.append(result)
        for marker, e in errors.items():
            summary.append(dict(condition=condition,marker=marker,frames=len(e),
                                detected=len(e),mean_error_px=float(np.mean(e)),
                                rmse_px=float(np.sqrt(np.mean(np.square(e)))),
                                max_error_px=float(max(e))))
    for name, rows in [("python_reference_validation.csv", summary), ("python_reference_tracks.csv", all_tracks)]:
        with (ROOT / "outputs" / name).open("w", newline="") as f:
            writer = csv.DictWriter(f, fieldnames=list(rows[0]))
            writer.writeheader()
            writer.writerows(rows)
    for row in summary:
        print(row)
    assert all(r["max_error_px"] <= .5 for r in summary), "Synthetic reference check failed"


if __name__ == "__main__":
    main()
