# Run from the repository root: Rscript run_demo.R
# Load the reusable functions defined in the three R scripts.
source("R/marker_tracking.R")
source("R/kinematic_analysis.R")
source("R/visualisation.R")
dir.create("outputs/figures", recursive = TRUE, showWarnings = FALSE)
# Ground truth is generated from the synthetic marker positions, not measured from people.
truth <- read.csv("demo/ground_truth.csv", stringsAsFactors = FALSE)
# Repeat the same pipeline for slow and fast clips; lapply returns one result per condition.
results <- lapply(c("slow", "fast"), function(condition) {
  tracks <- track_video(file.path("demo", paste0(condition, "_walking.mp4")), fps = 10)
  # Derive illustrative 2D geometry from the detected positions.
  tracks <- add_kinematics(tracks)
  # Export frame-level tracking/geometry data and save a visualisation.
  write.csv(tracks, file.path("outputs", paste0(condition, "_marker_coordinates.csv")),
            row.names = FALSE)
  plot_tracks(tracks, file.path("outputs/figures", paste0(condition, "_tracks.png")),
              condition)
  # Return marker-level accuracy metrics for this condition.
  compare_ground_truth(tracks, truth, condition)
})
# Stack the slow and fast accuracy summaries into a single results table.
metrics <- do.call(rbind, results)
write.csv(metrics, "outputs/r_validation.csv", row.names = FALSE)
print(metrics)
# The synthetic integration test requires all markers and a maximum 0.5 px error.
# This threshold is an engineering test criterion, not a clinical standard.
if (any(metrics$detected != metrics$frames) || any(!is.finite(metrics$max_error_px)) ||
    any(metrics$max_error_px > 0.5)) stop("Synthetic tracking accuracy check failed.")
