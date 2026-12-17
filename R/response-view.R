.hsa_temporal_spec <- function(analysis, unit, spec) {
  if (!is.null(analysis) &&
      ((!is.null(spec$unit) && !identical(unit, spec$unit)) ||
       (!is.null(spec$wavelength) &&
        !isTRUE(analysis$band$wavelength == spec$wavelength)))) {
    cli::cli_abort("A unit or wavelength does not match the fixed display.")
  }
}

.hsa_temporal_scope <- function(analysis) {
  if (is.null(analysis)) return(NULL)
  scope <- if (identical(analysis$policy, "exploratory")) {
    "Exploratory support"
  } else if (identical(analysis$support$scope, "native")) {
    "Conditional native support"
  } else {
    "Strict support"
  }
  if (!is.null(analysis$motion)) scope <- paste(scope, "/ motion proposal")
  scope
}

#' Display a fixed-grid temporal response
#'
#' Use one fixed range across compatible windows and inspect support with
#' a second panel. The original hypervideoR receipt is checked on every
#' call. Row one is at the top. Coordinates refer to the selected grid.
#' The display performs no registration or calibration. A passing quality
#' rule alone cannot establish tissue identity, calibration or uncertainty.
#'
#' @param map Unmodified result of `hypervideoR::hv_response_map()`.
#' @param spec Output of [hsa_display_spec()]. Use the measurement unit for
#'   mean or peak change, that unit followed by a space and `s` for signed
#'   area, `s` for duration or peak time, and `fraction` for coverage.
#' @param metric Which endpoint or support diagnostic to display.
#'   Peak time is in elapsed seconds from the source clock origin.
#' @param expected Optional product digest of the originating block.
#' @return A ggplot with display limits, coverage rule, grid, original
#'   frame and support information available via [hsa_provenance()].
#'   Unsupported responses use the invalid colour. The coverage and
#'   duration fields remain visible even below the inclusion threshold.
#' @examples
#' if (requireNamespace("hypervideoR", quietly = TRUE) &&
#'     "hv_response_map" %in% getNamespaceExports("hypervideoR")) {
#'   h <- hypervideoR::hv_open(hypervideoR::hv_example())
#'   b <- tryCatch(hypervideoR::hv_read_block(h, bands = 7),
#'                 finally = hypervideoR::hv_close(h))
#'   m <- hypervideoR::hv_response_map(b, 1, b$frames$time[c(1, 3)], .25)
#'   s <- hsa_display_spec(c(-250, 250), unit = "native", wavelength = 600)
#'   print(hsa_response_view(m, s))
#' }
#' @export
hsa_response_view <- function(
  map, spec,
  metric = c("mean", "area", "peak", "peak_time", "coverage", "duration"),
  expected = NULL
) {
  metric <- match.arg(metric)
  .hsa_check_spec(spec)
  check <- .hsa_reader_validator("hv_validate_response")
  if (!isTRUE(check(map, expected))) cli::cli_abort("Invalid response receipt.")
  a <- map$analysis
  unit <- switch(metric,
    coverage = "fraction", duration = "s", peak_time = "s",
    area = paste(a$unit, "s"), a$unit
  )
  .hsa_temporal_spec(a, unit, spec)
  label <- switch(metric,
    mean = "Mean change", area = "Signed area", peak = "Peak change",
    peak_time = "Time of observed peak", coverage = "Time coverage",
    duration = "Supported duration"
  )
  z <- map[[metric]]
  usable <- is.finite(z)
  if (!any(usable)) {
    cli::cli_abort("No supported response. Inspect coverage or duration.")
  }
  clipped <- usable & (z < spec$limits[1] | z > spec$limits[2])
  d <- .as_long(z)
  d$eligible <- as.vector(map$valid)
  d$coverage <- as.vector(map$coverage)
  d$unknown <- as.vector(map$unknown)
  caption <- paste(
    "Gap limit", a$max_gap, "s / minimum coverage", a$coverage,
    "/", sum(!map$valid), "ineligible /", sum(clipped), "clipped"
  )
  p <- ggplot2::ggplot(d, ggplot2::aes(x = .data$x, y = .data$y,
                                       fill = .data$value)) +
    ggplot2::geom_raster(interpolate = FALSE) +
    ggplot2::scale_y_reverse() +
    ggplot2::coord_fixed(expand = FALSE) +
    ggplot2::scale_fill_gradientn(
      colours = spec$colours, limits = spec$limits,
      oob = scales::squish, na.value = unname(spec$states["invalid"])
    ) +
    ggplot2::labs(
      title = paste(label, "on the fixed grid"),
      subtitle = paste(.hsa_temporal_scope(a), "/ baseline",
                       paste(a$baseline, collapse = " to "), "s"),
      x = "Column", y = "Row", fill = unit, caption = caption
    ) +
    ggplot2::theme_bw(base_size = 11) +
    ggplot2::theme(panel.grid = ggplot2::element_blank())
  attr(p, "hsa_provenance") <- list(
    spec = spec, digest = map$digest, metric = metric, unit = unit,
    analysis = a, geometry = map$geometry, frames = map$frames,
    usable = sum(usable), clipped = sum(clipped), ineligible = sum(!map$valid),
    unknown = sum(map$unknown)
  )
  p
}
