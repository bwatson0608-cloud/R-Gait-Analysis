# Post-dissertation addition: descriptive 2D geometry; not a clinical measure.
# Convert tracked positions to illustrative, uncalibrated 2D segment geometry.
add_kinematics <- function(df) {
  # Two vectors originate at the knee: one towards the hip, one towards the foot.
  ax <- df$hip_x - df$knee_x; ay <- df$hip_y - df$knee_y
  bx <- df$foot_x - df$knee_x; by <- df$foot_y - df$knee_y
  # Pythagorean theorem gives straight-line segment lengths in pixels.
  df$thigh_length_px <- sqrt(ax^2 + ay^2)
  df$shank_length_px <- sqrt(bx^2 + by^2)
  # Dot-product formula: cos(angle) = (a · b) / (|a| × |b|).
  # A zero-length vector has no defined angle; return NA instead.
  denom <- df$thigh_length_px * df$shank_length_px
  cosine <- ifelse(denom > 0, (ax * bx + ay * by) / denom, NA_real_)
  # Clamp rounding noise to [-1, 1], then convert radians to degrees.
  # A straight limb is 180 degrees here; this is not clinical knee flexion.
  df$knee_included_angle_deg <- acos(pmax(-1, pmin(1, cosine))) * 180 / pi
  df
}

# Compare predictions against programmed coordinates in synthetic video only.
compare_ground_truth <- function(tracks, truth, condition) {
  truth <- truth[truth$condition == condition, ]
  if (anyDuplicated(tracks$frame_number) || anyDuplicated(truth$frame_number) ||
      !setequal(tracks$frame_number, truth$frame_number))
    stop("Track and truth frame IDs must match exactly and be unique.")
  # Align by frame ID rather than assuming the input table order matches.
  idx <- match(tracks$frame_number, truth$frame_number)
  do.call(rbind, lapply(c("hip", "knee", "foot"), function(marker) {
    dx <- tracks[[paste0(marker, "_x")]] - truth[[paste0(marker, "_x")]][idx]
    dy <- tracks[[paste0(marker, "_y")]] - truth[[paste0(marker, "_y")]][idx]
    # Euclidean distance is the magnitude of the 2D position error in pixels.
    error <- sqrt(dx^2 + dy^2)
    # Count finite predictions and summarise the error among detected candidates.
    # On real footage a finite coordinate may be wrong; synthetic truth reveals this.
    detected <- is.finite(error)
    data.frame(condition = condition, marker = marker, frames = length(error),
               detected = sum(detected), detection_rate = mean(detected),
               mean_error_px = if (any(detected)) mean(error[detected]) else NA_real_,
               rmse_px = if (any(detected)) sqrt(mean(error[detected]^2)) else NA_real_,
               max_error_px = if (any(detected)) max(error[detected]) else NA_real_)
  }))
}
