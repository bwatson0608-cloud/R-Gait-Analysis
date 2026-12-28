# How the gait tracker works

This guide explains the portable version of Benjamin Watson's undergraduate marker-tracking project. The original script is preserved in [original/marker_tracking_5.0.R](../original/marker_tracking_5.0.R), with local paths redacted. This guide and the portable extension were prepared with AI assistance.

## Start here

`run_demo.R` is the entry point. It loads the tracking, geometry and visualisation functions, processes each of the two synthetic videos, exports results and compares the estimated marker positions against the known programmed positions.

The workflow is: **video → sampled PNG frames → brightness matrices → three candidate marker locations → coordinate table → geometry, graph and accuracy report.**

## The six main tracking functions

In [R/marker_tracking.R](../R/marker_tracking.R):

| Function | What it does | Why it matters |
|---|---|---|
| `image_to_matrix()` | Reads a PNG, converts colour into grayscale brightness and normalises pixels to 0–1. | Simplifies images into a numeric format that R can analyse. |
| `find_marker_in_section()` | Locates the brightest pixels and averages their coordinates. | Demonstrates an interpretable region-based detection rule; a low-contrast region returns NA. |
| `find_three_markers()` | Splits a frame into three vertical bands (hip, knee, foot), applies the detector and restores full-frame coordinates. | Reduces the search area and illustrates coordinate transformations. |
| `process_frame_folder()` | Applies the detector to all numbered images and creates a table with frame number, sample time and marker positions. | Automates repeatable processing across a video. |
| `extract_video_frames()` | Runs FFmpeg at a chosen sampling rate to create numbered PNG frames. | Integrates an external command-line tool with R. It refuses to overwrite a nonempty directory. |
| `track_video()` | Combines extraction and tracking, using a temporary folder. | Provides a convenient reusable interface for the whole workflow. |

The archived script was configured to sample at 1 FPS; the portable demonstration uses 10 FPS. The method assumes the camera view is arranged so the hip, knee and foot stay in their respective bands. It does not learn from images or use AI-based pose estimation.

## Coordinates and geometry

Each row represents a sampled frame. The x coordinate is the image column, increasing rightwards; y is the image row, increasing downwards. Coordinates are **one-based** (top-left pixel is x=1, y=1). For example, a marker at (120, 80) sits at column 120, row 80. The `*_pixels` columns count tied maximum-intensity pixels, not confidence or physical marker size.

In [R/kinematic_analysis.R](../R/kinematic_analysis.R), `add_kinematics()` constructs vectors from the knee to the hip and foot. Euclidean distance estimates thigh and shank lengths in pixels; the dot product gives the included knee angle in degrees. A straight limb corresponds to 180°. This is an uncalibrated two-dimensional image angle, not a clinical knee-flexion measurement, and the foot marker is treated as an approximate distal reference.

## Verification and outputs

The ground-truth CSV comes from the synthetic video generator: it specifies the programmed location of each marker in each frame. `compare_ground_truth()` matches frame IDs, computes x/y differences and uses Euclidean distance to estimate error in pixels. The detection rate is the proportion of finite estimates; RMSE is the square root of the mean squared position error among detections.

A successful [automated R run](https://github.com/bwatson0608-cloud/R-Gait-Analysis/actions/runs/52376602175) detected 300 of 300 synthetic marker positions over 100 frames, with 0 px mean, RMSE and maximum error. The independent Python check returned the same result. These clean synthetic clips are a controlled engineering test, not evidence of real-world or clinical accuracy.

[Unit tests](../tests/test_tracking.R) check tied brightest pixels, blank frames, 180-degree geometry and known PNG pixel orientation. The full demonstration additionally checks detection and error against synthetic ground truth.

## Files you can inspect after running the demo

| Output | Meaning |
|---|---|
| `outputs/slow_marker_coordinates.csv`, `outputs/fast_marker_coordinates.csv` | Frame-by-frame detections and 2D geometry. |
| `outputs/figures/slow_tracks.png`, `outputs/figures/fast_tracks.png` | Horizontal position over time for hip, knee and foot. |
| `outputs/r_validation.csv` | Marker-level detection and error metrics, grouped by walking condition. |

The plots and tables in the repository labelled Python reference results are from a separate check of the synthetic clips. R outputs are generated on demand by running `Rscript run_demo.R`.

## Explaining the project in an interview

The original dissertation work was the region-based brightest-pixel detection method, frame extraction through FFmpeg, export of coordinates and basic plotting. The later AI-assisted portfolio extension refactored the pipeline into portable functions, added synthetic fixtures, error metrics, unit tests, geometry and documentation. Explain both contributions separately. Potential next improvements would be adapting search regions to movement, distinguishing reflections from markers and validating calibrated footage against an independent method.
