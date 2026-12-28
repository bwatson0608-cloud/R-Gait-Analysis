# R Gait Analysis · 2D video marker tracking

**Benjamin Watson** · BSc (Hons) Medical Genetics, Swansea University (2026)  
Research prototype and post-dissertation portfolio extension

An accessible, R-based approach to extracting two-dimensional hip, knee and foot marker positions from video. The original dissertation investigated accessible alternatives to 3D motion capture for comparing fast and slow treadmill walking. This repository makes the original region-based brightest-pixel algorithm easier to reproduce and inspect, using entirely synthetic recordings.

![Synthetic demonstration frame](demo/example_frame.png)

## What it demonstrates

- FFmpeg integration and configurable video frame extraction.
- Grayscale image processing, matrix operations and custom region-of-interest detection in R.
- Automated coordinate export, visualisation and descriptive 2D geometry.
- Explicit synthetic ground truth, accuracy metrics and reproducible tests.

## Original work vs portfolio extension

| Original dissertation work | Post-dissertation development |
| --- | --- |
| Independently developed R script (version 5.0), region-based detection of hip/knee/foot markers, video processing, CSV outputs and plots | Portable functions, configurable sampling and regions, safety checks, synthetic videos and ground truth, additional geometric calculations, tests and documentation (AI-assisted) |

The archival script in `original/` preserves the historical algorithm. Personal machine paths have been redacted and an archival warning added; the source file supplied by the author remains unchanged outside this repository. Research participant footage, original coordinate exports and assessment materials are deliberately excluded. **Nothing in the synthetic demonstration is a dissertation research result.**

## Read the code

See the [annotated code walkthrough](docs/Code-Walkthrough.md) for a plain-English explanation of each tracking function, coordinates, geometry, validation metrics and outputs. The portable R scripts also include inline comments.

## Method

1. Extract frames with FFmpeg at a chosen sampling rate.
2. Convert each frame to grayscale and normalise its pixel intensities.
3. Divide the image vertically into hip (top 25%), knee (middle 40%) and foot (bottom 35%) regions.
4. Find maximal-intensity pixels within each region and average their coordinates when tied.
5. Export one-based (x, y) pixel coordinates (origin at top left), marker pixel counts and sample times.
6. In the portfolio extension, derive segment lengths and the included knee angle, and compare predicted positions against known synthetic coordinates.

## Quick start

Prerequisites: R, FFmpeg available on the PATH, and the R package `png` (the archived historical script uses `magick`). The lightweight Python demo generator is optional; synthetic videos and ground truth are included.

From the repository root:

```r
install.packages("png")
```

```bash
Rscript tests/test_tracking.R
Rscript run_demo.R
```

This runs the synthetic video pipeline and creates the per-condition coordinate CSVs, trajectory graphs and an `outputs/r_validation.csv` accuracy report. Each run extracts frames to its own temporary directory and cleans up only that directory. The script intentionally refuses to overwrite an existing nonempty frame directory.

To track a different video from R:

```r
source("R/marker_tracking.R")
tracks <- track_video("path/to/video.mp4", fps = 10, region_cuts = c(0.25, 0.65))
head(tracks)
```

Use only videos that you have permission to process. Region boundaries must be calibrated to the camera placement and markers.

### Regenerate the demonstration (optional)

Requires Python 3, Pillow, NumPy and FFmpeg with the libx264rgb encoder.

```bash
python -m pip install pillow numpy
python demo/generate_demo.py
python tests/verify_reference.py
```

The generator creates two 5-second, 10-FPS, 640×480 synthetic videos plus exact one-based marker positions. The independent Python reference checker decodes both videos and implements the same brightest-pixel region rule independently; it does **not** execute the R code.

## Verification

The synthetic video reference check recovered **300 of 300** marker coordinates across 100 frames, with a maximum Euclidean error of **0 px** against programmed positions. This is a deliberately simple, controlled engineering test, not evidence that the method performs equally well on real walking footage. See `outputs/python_reference_validation.csv`.

![Reference marker trajectories](outputs/figures/synthetic_reference_trajectories.png)

**R execution status:** The automated R unit tests and full video-processing demonstration [passed on GitHub Actions](https://github.com/bwatson0608-cloud/R-Gait-Analysis/actions/runs/52376602175). The R pipeline independently recovered 300 of 300 markers across 100 synthetic frames (100% detection; mean error, RMSE and maximum error of 0 px). These are controlled synthetic validation results, not evidence of clinical accuracy on real participant footage. The initial CI runs helped identify an image-decoding issue; the portable implementation now uses the R `png` package.

## Limitations

- Fixed vertical regions assume a suitably positioned side-view camera and markers that remain in their respective regions.
- Bright reflections, saturation, occlusion, dark frames and multiple candidate markers may produce incorrect or missing detections. A simple contrast check does not guarantee tracking validity.
- Pixel distances are uncalibrated; the included knee angle is a 2D image-plane angle, not a clinical or 3D joint measurement.
- The archived dissertation script was configured to sample at 1 frame per second; the synthetic demonstration uses 10 FPS. Sampling at 1 FPS cannot resolve many within-stride gait dynamics.
- The synthetic model is stylised and not physiologically validated; even perfect tracking on this fixture does not establish accuracy on real subjects.

## Repository layout

- `original/`: archival version of the student-written R script, with local paths redacted.
- `R/`: portable tracking, kinematics and plotting functions.
- `demo/`: generated videos, source generator and ground truth.
- `tests/`: R unit tests and independent Python reference check.
- `outputs/`: reference check metrics and trajectories; R-generated files appear after running the R demo.

No licence has been assigned pending confirmation of the author's and university's applicable rights. The repository is a private working portfolio until publication is approved.
