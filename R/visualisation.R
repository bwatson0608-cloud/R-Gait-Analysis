# Post-dissertation addition: reproducible saved plots.
plot_tracks <- function(df, path, condition) {
  grDevices::png(path, width = 1200, height = 700, res = 120)
  on.exit(grDevices::dev.off())
  par(mar = c(4.5, 4.5, 3, 1), las = 1)
  colors <- c("#0072B2", "#009E73", "#D55E00")
  coordinates <- as.matrix(df[, c("hip_x", "knee_x", "foot_x")])
  if (!any(is.finite(coordinates))) stop("No finite x coordinates to plot.")
  matplot(df$time_s, coordinates, type = "l", lty = 1, lwd = 2,
          col = colors, xlab = "Time (s)", ylab = "Horizontal position (px)",
          main = paste("Synthetic", condition, "walking — marker positions"))
  legend("topright", c("Hip", "Knee", "Foot"), col = colors, lty = 1,
         lwd = 2, bty = "n")
}
