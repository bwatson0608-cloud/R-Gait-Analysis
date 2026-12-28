# Run from the repository root: Rscript run_demo.R
source("R/marker_tracking.R")
source("R/kinematic_analysis.R")
source("R/visualisation.R")
dir.create("outputs/figures", recursive = TRUE, showWarnings = FALSE)
truth <- read.csv("demo/ground_truth.csv", stringsAsFactors = FALSE)
results <- lapply(c("slow", "fast"), function(condition) {
  tracks <- track_video(file.path("demo", paste0(condition, "_walking.mp4")), fps = 10)
  tracks <- add_kinematics(tracks)
  write.csv(tracks, file.path("outputs", paste0(condition, "_marker_coordinates.csv")),
            row.names = FALSE)
  plot_tracks(tracks, file.path("outputs/figures", paste0(condition, "_tracks.png")),
              condition)
  compare_ground_truth(tracks, truth, condition)
})
metrics <- do.call(rbind, results)
write.csv(metrics, "outputs/r_validation.csv", row.names = FALSE)
print(metrics)
if (any(metrics$detected != metrics$frames) || any(!is.finite(metrics$max_error_px)) ||
    any(metrics$max_error_px > 0.5)) stop("Synthetic tracking accuracy check failed.")
