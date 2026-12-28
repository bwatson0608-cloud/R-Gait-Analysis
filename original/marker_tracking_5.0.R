# ARCHIVAL COPY: original algorithm, with personal local paths redacted.
# Review before running: the historical script clears existing frame folders.

# ============================================================
# Marker Tracking Script - Two Videos
# 3 markers using brightest pixel in custom regions
# Frame extraction done with FFmpeg via direct file path
# ============================================================


# ------------------------------------------------------------
# 1. Install packages (run once only if needed)
# ------------------------------------------------------------
# install.packages("magick")
# install.packages("dplyr")


# ------------------------------------------------------------
# 2. Load packages
# ------------------------------------------------------------
library(magick)
library(dplyr)


# ------------------------------------------------------------
# 3. Set working directory
# ------------------------------------------------------------
setwd("REPLACE_WITH_PROJECT_DIRECTORY")
print(getwd())


# ------------------------------------------------------------
# 4. Set direct FFmpeg path
# ------------------------------------------------------------
ffmpeg_path <- "REPLACE_WITH_FFMPEG_EXECUTABLE"

if (!file.exists(ffmpeg_path)) {
  stop("FFmpeg executable not found. Check the path.")
}

print("FFmpeg found successfully.")
print(ffmpeg_path)


# ------------------------------------------------------------
# 5. Create folders if they do not exist
# ------------------------------------------------------------
dir.create("frames_video1", showWarnings = FALSE)
dir.create("frames_video2", showWarnings = FALSE)
dir.create("output", showWarnings = FALSE)


# ------------------------------------------------------------
# 6. Clear old frame images from previous runs
# ------------------------------------------------------------
old_frames1 <- list.files("frames_video1", full.names = TRUE)
if (length(old_frames1) > 0) {
  file.remove(old_frames1)
}

old_frames2 <- list.files("frames_video2", full.names = TRUE)
if (length(old_frames2) > 0) {
  file.remove(old_frames2)
}


# ------------------------------------------------------------
# 7. Video file names
# ------------------------------------------------------------
video1_file <- "myvideo.mp4.mp4"
video2_file <- "myvideo2.mp4.mp4"

# If your files are actually:
# video1_file <- "myvideo.mp4.mp4"
# video2_file <- "myvideo2.mp4.mp4"

print(paste("Video 1 exists:", file.exists(video1_file)))
print(paste("Video 2 exists:", file.exists(video2_file)))

if (!file.exists(video1_file)) {
  stop(paste("File not found:", video1_file))
}

if (!file.exists(video2_file)) {
  stop(paste("File not found:", video2_file))
}


# ------------------------------------------------------------
# 8. Convert image to grayscale matrix
# ------------------------------------------------------------
image_to_matrix <- function(file) {
  
  img <- image_read(file)
  img_gray <- image_convert(img, colorspace = "gray")
  
  info <- image_info(img_gray)
  width <- info$width
  height <- info$height
  
  img_data <- image_data(img_gray, channels = "gray")
  pixel_values <- as.integer(img_data)
  
  mat <- matrix(pixel_values, nrow = height, ncol = width, byrow = TRUE)
  
  mat <- mat - min(mat, na.rm = TRUE)
  if (max(mat, na.rm = TRUE) > 0) {
    mat <- mat / max(mat, na.rm = TRUE)
  }
  
  return(mat)
}


# ------------------------------------------------------------
# 9. Find brightest point inside one image section
# ------------------------------------------------------------
find_marker_in_section <- function(mat_section) {
  
  max_value <- max(mat_section, na.rm = TRUE)
  
  if (is.infinite(max_value) || is.na(max_value)) {
    return(data.frame(
      x = NA,
      y = NA,
      n_pixels = 0
    ))
  }
  
  pts <- which(mat_section == max_value, arr.ind = TRUE)
  
  if (nrow(pts) == 0) {
    return(data.frame(
      x = NA,
      y = NA,
      n_pixels = 0
    ))
  }
  
  y_center <- mean(pts[, 1])
  x_center <- mean(pts[, 2])
  
  return(data.frame(
    x = x_center,
    y = y_center,
    n_pixels = nrow(pts)
  ))
}


# ------------------------------------------------------------
# 10. Find 3 markers using custom vertical regions
# ------------------------------------------------------------
find_three_markers <- function(mat) {
  
  h <- nrow(mat)
  
  # top 25% = hip
  # middle 40% = knee
  # bottom 35% = foot
  cut1 <- floor(h * 0.25)
  cut2 <- floor(h * 0.65)
  
  hip_mat  <- mat[1:cut1, , drop = FALSE]
  knee_mat <- mat[(cut1 + 1):cut2, , drop = FALSE]
  foot_mat <- mat[(cut2 + 1):h, , drop = FALSE]
  
  hip  <- find_marker_in_section(hip_mat)
  knee <- find_marker_in_section(knee_mat)
  foot <- find_marker_in_section(foot_mat)
  
  knee$y <- knee$y + cut1
  foot$y <- foot$y + cut2
  
  hip <- hip %>%
    rename(hip_x = x, hip_y = y, hip_pixels = n_pixels)
  
  knee <- knee %>%
    rename(knee_x = x, knee_y = y, knee_pixels = n_pixels)
  
  foot <- foot %>%
    rename(foot_x = x, foot_y = y, foot_pixels = n_pixels)
  
  result <- cbind(hip, knee, foot)
  return(result)
}


# ------------------------------------------------------------
# 11. Process one image file
# ------------------------------------------------------------
process_image_three_markers <- function(file) {
  
  mat <- image_to_matrix(file)
  markers <- find_three_markers(mat)
  
  markers$file <- basename(file)
  
  markers <- markers %>%
    select(
      file,
      hip_x, hip_y, hip_pixels,
      knee_x, knee_y, knee_pixels,
      foot_x, foot_y, foot_pixels
    )
  
  return(markers)
}


# ------------------------------------------------------------
# 12. Extract frames from video using FFmpeg
# ------------------------------------------------------------
extract_video_frames <- function(video_file, output_folder, fps = 1) {
  
  if (!file.exists(video_file)) {
    stop(paste("Video file not found:", video_file))
  }
  
  dir.create(output_folder, showWarnings = FALSE)
  
  old_files <- list.files(output_folder, full.names = TRUE)
  if (length(old_files) > 0) {
    file.remove(old_files)
  }
  
  output_pattern <- file.path(output_folder, "frame_%03d.png")
  
  cmd <- paste(
    shQuote(ffmpeg_path),
    "-y -i",
    shQuote(video_file),
    "-vf",
    shQuote(paste0("fps=", fps)),
    shQuote(output_pattern)
  )
  
  print("Running FFmpeg command:")
  print(cmd)
  
  status <- system(cmd)
  
  if (status != 0) {
    stop(paste("FFmpeg failed for file:", video_file))
  }
  
  extracted_files <- list.files(
    output_folder,
    pattern = "\\.png$",
    full.names = TRUE
  )
  
  print(paste("Frames extracted from", video_file, "into", output_folder))
  print(paste("Number of frames extracted:", length(extracted_files)))
  
  if (length(extracted_files) == 0) {
    stop(paste("No frames were extracted from:", video_file))
  }
}


# ------------------------------------------------------------
# 13. Process all frame images in one folder
# ------------------------------------------------------------
process_frame_folder <- function(frame_folder, output_csv) {
  
  frame_files <- list.files(
    frame_folder,
    pattern = "\\.(png|jpg|jpeg|bmp)$",
    full.names = TRUE,
    ignore.case = TRUE
  )
  
  frame_files <- sort(frame_files)
  
  print(paste("Frame files found in", frame_folder, ":"))
  print(frame_files)
  
  if (length(frame_files) == 0) {
    stop(paste("No frame image files found in", frame_folder))
  }
  
  frame_results <- do.call(
    rbind,
    lapply(frame_files, process_image_three_markers)
  )
  
  frame_results$frame_number <- seq_len(nrow(frame_results))
  
  frame_results <- frame_results %>%
    select(
      frame_number, file,
      hip_x, hip_y, hip_pixels,
      knee_x, knee_y, knee_pixels,
      foot_x, foot_y, foot_pixels
    )
  
  write.csv(frame_results, output_csv, row.names = FALSE)
  print(paste("Saved results to", output_csv))
  
  return(frame_results)
}


# ------------------------------------------------------------
# 14. Extract and process video 1
# ------------------------------------------------------------
extract_video_frames(
  video_file = video1_file,
  output_folder = "frames_video1",
  fps = 1
)

video1_results <- process_frame_folder(
  frame_folder = "frames_video1",
  output_csv = "output/video1_marker_locations.csv"
)


# ------------------------------------------------------------
# 15. Extract and process video 2
# ------------------------------------------------------------
extract_video_frames(
  video_file = video2_file,
  output_folder = "frames_video2",
  fps = 1
)

video2_results <- process_frame_folder(
  frame_folder = "frames_video2",
  output_csv = "output/video2_marker_locations.csv"
)


# ------------------------------------------------------------
# 16. Optional plots for video 1
# ------------------------------------------------------------
if (!is.null(video1_results) && nrow(video1_results) > 0) {
  
  plot(
    video1_results$frame_number,
    video1_results$hip_x,
    type = "b",
    xlab = "Frame Number",
    ylab = "Hip X Position",
    main = "Video 1 - Hip X Position"
  )
  
  plot(
    video1_results$frame_number,
    video1_results$knee_x,
    type = "b",
    xlab = "Frame Number",
    ylab = "Knee X Position",
    main = "Video 1 - Knee X Position"
  )
  
  plot(
    video1_results$frame_number,
    video1_results$foot_x,
    type = "b",
    xlab = "Frame Number",
    ylab = "Foot X Position",
    main = "Video 1 - Foot X Position"
  )
}


# ------------------------------------------------------------
# 17. Optional plots for video 2
# ------------------------------------------------------------
if (!is.null(video2_results) && nrow(video2_results) > 0) {
  
  plot(
    video2_results$frame_number,
    video2_results$hip_x,
    type = "b",
    xlab = "Frame Number",
    ylab = "Hip X Position",
    main = "Video 2 - Hip X Position"
  )
  
  plot(
    video2_results$frame_number,
    video2_results$knee_x,
    type = "b",
    xlab = "Frame Number",
    ylab = "Knee X Position",
    main = "Video 2 - Knee X Position"
  )
  
  plot(
    video2_results$frame_number,
    video2_results$foot_x,
    type = "b",
    xlab = "Frame Number",
    ylab = "Foot X Position",
    main = "Video 2 - Foot X Position"
  )
}


# ------------------------------------------------------------
# 18. Finished
# ------------------------------------------------------------
print("Script finished.")