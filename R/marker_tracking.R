# Portable adaptation of Benjamin Watson's original marker-tracking algorithm.
# Coordinates use a one-based image origin at the top left (x right, y down).
# 1. Convert a video frame into a numeric brightness matrix.
# Input: path to a PNG frame. Output: rows = y, columns = x, values 0–1.
image_to_matrix <- function(file) {
  if (!requireNamespace("png", quietly = TRUE))
    stop("Install the R package png: install.packages('png')")
  pixels <- png::readPNG(file)
  # readPNG returns row (y), column (x), then channel for colour images.
  if (length(dim(pixels)) == 2L) {
    mat <- pixels
  } else if (dim(pixels)[3] >= 3L) {
    # Weighted RGB luminance: green contributes most to perceived brightness.
    mat <- 0.2126 * pixels[, , 1] + 0.7152 * pixels[, , 2] + 0.0722 * pixels[, , 3]
  } else {
    mat <- pixels[, , 1]
  }
  # Min-max scaling improves comparability within each frame; blank frames stay zero.
  lo <- min(mat); hi <- max(mat)
  if (hi == lo) return(matrix(0, nrow(mat), ncol(mat)))
  (mat - lo) / (hi - lo)
}

# 2. Locate the brightest region pixels and average their coordinates.
# Multiple tied pixels are treated as one candidate centroid, not separate markers.
find_marker_in_section <- function(mat_section, min_contrast = 0.05) {
  if (length(mat_section) == 0L || !any(is.finite(mat_section)))
    return(data.frame(x = NA_real_, y = NA_real_, n_pixels = 0L))
  hi <- max(mat_section, na.rm = TRUE)
  lo <- min(mat_section, na.rm = TRUE)
  # Low contrast suggests absence of a useful candidate; NA marks missing data.
  # High contrast alone does not prove a valid anatomical marker.
  if (!is.finite(hi) || hi - lo < min_contrast)
    return(data.frame(x = NA_real_, y = NA_real_, n_pixels = 0L))
  # arr.ind returns matrix row/column indices. Columns are x; rows are y.
  pts <- which(mat_section == hi, arr.ind = TRUE)
  data.frame(x = mean(pts[, 2]), y = mean(pts[, 1]), n_pixels = nrow(pts))
}

# 3. Divide a frame into three vertical search bands.
# Defaults: top 25% hip, next 40% knee, bottom 35% foot; adjust to camera view.
find_three_markers <- function(mat, region_cuts = c(0.25, 0.65),
                               min_contrast = 0.05) {
  stopifnot(is.matrix(mat), nrow(mat) >= 3, length(region_cuts) == 2,
            all(is.finite(region_cuts)), 0 < region_cuts[1],
            region_cuts[1] < region_cuts[2], region_cuts[2] < 1)
  # Convert fractional cut positions to integer pixel rows.
  cuts <- floor(nrow(mat) * region_cuts)
  stopifnot(cuts[1] >= 1, cuts[2] > cuts[1], cuts[2] < nrow(mat))
  bounds <- c(0, cuts, nrow(mat))
  labels <- c("hip", "knee", "foot")
  out <- lapply(seq_along(labels), function(i) {
    region <- mat[(bounds[i] + 1):bounds[i + 1], , drop = FALSE]
    point <- find_marker_in_section(region, min_contrast)
    # Convert the region-local y coordinate back to full-frame coordinates.
    point$y <- point$y + bounds[i]
    names(point) <- paste0(labels[i], c("_x", "_y", "_pixels"))
    point
  })
  # Combine the three one-row marker tables into one row for this frame.
  do.call(cbind, out)
}

# 4. Apply the same tracker to every extracted PNG in chronological order.
# Output: one row per sampled frame, with coordinates and candidate pixel counts.
process_frame_folder <- function(frame_folder, fps, region_cuts = c(0.25, 0.65)) {
  stopifnot(length(fps) == 1L, is.finite(fps), fps > 0)
  files <- sort(list.files(frame_folder, pattern = "^frame_[0-9]{6}\\.png$",
                         full.names = TRUE))
  if (!length(files)) stop("No frame images found in ", frame_folder)
  result <- do.call(rbind, lapply(files, function(f)
    find_three_markers(image_to_matrix(f), region_cuts)))
  # The sampled time starts at zero and increments by 1/fps seconds.
  data.frame(frame_number = seq_along(files), time_s = (seq_along(files) - 1) / fps,
             file = basename(files), result, check.names = FALSE)
}

# 5. Call FFmpeg to sample the input video into numbered PNG files.
# fps is the chosen sampling rate, not necessarily the source video's native rate.
extract_video_frames <- function(video_file, output_folder, fps = 10,
                                 ffmpeg_path = Sys.which("ffmpeg")) {
  stopifnot(length(fps) == 1L, is.finite(fps), fps > 0)
  if (!file.exists(video_file)) stop("Video not found: ", video_file)
  if (!nzchar(ffmpeg_path) || !file.exists(ffmpeg_path)) stop("FFmpeg not found.")
  # Avoid overwriting or deleting any pre-existing files in a user directory.
  if (dir.exists(output_folder) && length(list.files(output_folder, all.files = TRUE,
                                                      no.. = TRUE)))
    stop("Refusing to overwrite nonempty frame directory: ", output_folder)
  dir.create(output_folder, recursive = TRUE, showWarnings = FALSE)
  # system2 invokes an external program; shQuote handles spaces in file paths.
  status <- system2(ffmpeg_path, c("-hide_banner", "-loglevel", "error", "-n",
                   "-i", shQuote(normalizePath(video_file)), "-vf",
                   shQuote(paste0("fps=", fps)),
                   shQuote(file.path(output_folder, "frame_%06d.png"))))
  if (status != 0) stop("FFmpeg exited with status ", status)
  invisible(output_folder)
}

# 6. Convenience function: extract frames, track markers and return a data frame.
track_video <- function(video_file, fps = 10, region_cuts = c(0.25, 0.65)) {
  frames <- tempfile("gait_frames_")
  # Clean up only the unique temporary frame folder when the function exits.
  on.exit(unlink(frames, recursive = TRUE), add = TRUE)
  extract_video_frames(video_file, frames, fps)
  process_frame_folder(frames, fps, region_cuts)
}
