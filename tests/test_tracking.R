source("R/marker_tracking.R")
source("R/kinematic_analysis.R")
# Unit test: asymmetric width and height, known marker centers with tied pixels.
m <- matrix(0, nrow = 20, ncol = 30)
m[3, 5:7] <- 1
m[10:12, 11] <- 1
m[18, 22] <- 1
out <- find_three_markers(m)
stopifnot(out$hip_x == 6, out$hip_y == 3, out$hip_pixels == 3,
          out$knee_x == 11, out$knee_y == 11, out$foot_x == 22, out$foot_y == 18)
blank <- find_three_markers(matrix(0, 20, 30))
stopifnot(is.na(blank$hip_x), blank$hip_pixels == 0)
straight <- data.frame(hip_x=5, hip_y=2, knee_x=5, knee_y=4, foot_x=5, foot_y=6)
stopifnot(abs(add_kinematics(straight)$knee_included_angle_deg - 180) < 1e-8)
# Integration unit: verify image orientation through magick using a real PNG.
if (requireNamespace("magick", quietly=TRUE)) {
  f <- tempfile(fileext=".png")
  # Explicit PGM raster is row-major, avoiding compositing gravity/offset ambiguity.
  pgm <- tempfile(fileext=".pgm")
  pixels <- matrix(0L, 20, 30)
  pixels[3, 5] <- 255L
  writeBin(c(charToRaw("P5\n30 20\n255\n"), as.raw(c(t(pixels)))), pgm)
  magick::image_write(magick::image_read(pgm), f, format = "png")
  unlink(pgm)
  mat <- image_to_matrix(f)
  print(which(mat == max(mat), arr.ind = TRUE))
  stopifnot(identical(dim(mat), c(20L,30L)), mat[3,5] == 1, sum(mat) == 1)
  unlink(f)
}
cat("Tracking and geometry unit tests passed.\n")
