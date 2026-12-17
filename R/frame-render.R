#' Fixed-scale rendering of checked spectral blocks
#'
#' Share one display specification across all frames of a comparison.
#' The band index refers to a column of the selected band table. Missing
#' times remain missing. This interface performs no calibration or registration.
#' Conditional native readings are labelled on the plot. Provenance retains
#' the selected quality plane, source evidence and original frame warnings.
#' Spectral flux measures change along bands, while event curves use elapsed time.
#' Reference calibration requires verification through hypervideoR. The
#' selected plane of standard uncertainties is saved in the uncertainty
#' field of the plot provenance, independently of display limits.
#' @param limits Two increasing fixed rendering limits.
#' @param palette Palette accepted by [hsa_palette()].
#' @param unit Optional required unit of the input block.
#' @param wavelength Optional required measured wavelength in nm.
#' @param reference Identifier of the reference used to set the limits.
#' @param frame Plain spectral block containing values and valid arrays in
#'   row, column, band, slot order, a spatial mask, band_valid matrix,
#'   frames and bands tables, geometry, quantity and provenance.
#' @param spec Output of hsa_display_spec().
#' @param slot_id Original positive slot, required when more than one exists.
#' @param band One-based position in the selected band table.
#' @param expected Optional named list of frame_id, interpretation or product
#'   to guard against stale playback responses.
#' @param summary Data frame in acquisition order with numeric time in seconds
#'   and value, logical valid and optional lower, upper and segment columns.
#'   State, skipped slots and explicit clock breaks also split runs.
#'   Use one sequence and clock. Tracked series require the matching
#'   hypervideoR validator and retain the original motion gap limit.
#' @param events Optional finite elapsed times of already estimated events.
#' @param max_gap Maximum elapsed seconds across which a line may be drawn.
#' @return A fixed display specification, a list containing a colour raster,
#'   legend, quality states, source coordinates, plot and provenance, or a
#'   ggplot of observed runs with explicit breaks.
#' @examples
#' spec <- hsa_display_spec(c(0, 1), unit = "fraction")
#' hsa_event_view(data.frame(time = c(0, 1, 3), value = c(0, .5, 1),
#'                           valid = c(TRUE, FALSE, TRUE)), spec, max_gap = 1)
#' @export
hsa_display_spec <- function(limits, palette = "viridis", unit = NULL,
                             wavelength = NULL, reference = "explicit") {
  if (!is.null(wavelength) && (!is.numeric(wavelength) || length(wavelength) != 1L ||
      !is.finite(wavelength) || wavelength <= 0)) cli::cli_abort("Invalid wavelength.")
  if (!is.null(unit)) unit <- .validate_value_label(unit)
  palette <- .resolve_palette(palette)
  out <- list(version = 1L, limits = .validate_display_limits(limits),
              reference = .validate_value_label(reference), unit = unit,
              wavelength = wavelength, palette = palette, colours = hsa_palette(palette),
              states = c(invalid = "#FF00FF", unknown = "#A0A0A0",
                         saturated = "#FF4500", outside = "#00000000"),
              clipping = "squish", interpolation = "nearest")
  out$digest <- digest::digest(out, algo = "sha256")
  out
}

.hsa_check_spec <- function(spec) {
  key <- spec$digest
  spec$digest <- NULL
  if (!identical(spec$version, 1L) || !identical(key, digest::digest(spec, algo = "sha256"))) {
    cli::cli_abort("Invalid or changed display specification.")
  }
}

#' @rdname hsa_display_spec
#' @export
hsa_render_frame <- function(frame, spec, slot_id = NULL, band = 1L, expected = NULL) {
  .hsa_check_spec(spec)
  d <- dim(frame$values)
  f <- frame$frames
  if (length(d) != 4L || !is.numeric(frame$values) || !is.data.frame(f) ||
      nrow(f) != d[4] || !is.numeric(f$slot) || anyDuplicated(f$slot) ||
      any(!is.finite(f$slot) | f$slot < 1 | f$slot != floor(f$slot)) ||
      !is.data.frame(frame$bands) || nrow(frame$bands) != d[3] ||
      !is.logical(frame$valid) || !identical(dim(frame$valid), d) ||
      !is.logical(frame$spatial) || !identical(dim(frame$spatial), d[c(1,2,4)]) ||
      !is.logical(frame$band_valid) || !identical(dim(frame$band_valid), d[3:4])) {
    cli::cli_abort("Invalid spectral block or inconsistent support.")
  }
  if (is.null(slot_id) && nrow(f) == 1L) slot_id <- f$slot
  if (!is.numeric(slot_id) || length(slot_id) != 1L || !slot_id %in% f$slot) {
    cli::cli_abort("Select one known original slot.")
  }
  i <- match(slot_id, f$slot)
  band <- .validate_count(band, "band")
  if (band > d[3]) cli::cli_abort("Unknown band.")
  wl <- frame$bands$wavelength[band]
  unit <- frame$quantity$unit
  quality <- frame$quality
  if (!is.null(quality)) {
    if (!identical(dim(quality), d[c(1,2,4)])) cli::cli_abort("Invalid quality plane.")
    quality <- matrix(quality[,,i], d[1], d[2])
  }
  original <- frame[["stored_quality"]]
  if (!is.null(original)) {
    if (!is.numeric(original) || !identical(dim(original), d[c(1,2,4)])) {
      cli::cli_abort("Invalid original quality plane.")
    }
    original <- matrix(original[,,i], d[1], d[2])
  }
  if (!is.null(frame$provenance[["observation_sha256"]])) {
    check <- .hsa_reader_validator("hv_validate_block")
    if (!isTRUE(check(frame))) cli::cli_abort("Invalid observation receipt.")
  }
  native <- .hsa_native_support(frame)
  uncertainty <- .hsa_reference_uncertainty(frame)
  if ((!is.null(spec$unit) && !identical(unit, spec$unit)) ||
      (!is.null(spec$wavelength) && !isTRUE(wl == spec$wavelength))) {
    cli::cli_abort("Input unit or wavelength does not match the fixed display.")
  }
  ids <- list(frame_id = f$frame_id[i], interpretation = frame$provenance$interpretation,
              product = frame$provenance$product)
  if (length(expected) && (!is.list(expected) || is.null(names(expected)) ||
      anyDuplicated(names(expected)) || !all(names(expected) %in% names(ids)) ||
      !identical(ids[names(expected)], expected))) cli::cli_abort("Stale frame response.")
  pix <- function(x) matrix(x, d[1], d[2])
  v <- pix(frame$values[,,band,i])
  ok <- pix(frame$valid[,,band,i]) & pix(frame$spatial[,,i]) & frame$band_valid[band,i]
  if (!is.null(original)) ok <- ok & original == 0L
  state <- pix("valid")
  state[!is.finite(v) | (!is.na(ok) & !ok)] <- "invalid"
  state[is.na(ok)] <- "unknown"
  for (flag in c("saturated", "outside")) {
    mask <- frame[[flag]]
    if (!is.null(mask)) {
      if (!is.logical(mask) || !identical(dim(mask), d[c(1,2,4)])) cli::cli_abort("Invalid flag mask.")
      state[pix(mask[,,i]) %in% TRUE] <- flag
    }
  }
  good <- state == "valid"
  hex <- pix(spec$states[state])
  z <- pmin(1, pmax(0, .rescale_affine(v[good], spec$limits)))
  hex[good] <- spec$colours[1L + round(z * (length(spec$colours) - 1L))]
  record <- list(schema_version = "2.0", frame = f[i,,drop = FALSE],
                 spec = spec, source = frame$provenance, geometry = frame$geometry,
                 band = frame$bands[band,,drop = FALSE], quantity = frame$quantity,
                 quality = quality, stored_quality = original,
                 usable = sum(good), clipped = sum(good & (v < spec$limits[1] | v > spec$limits[2])))
  if (!is.null(uncertainty)) {
    record$uncertainty <- pix(uncertainty[,,band,i])
  }
  df <- .as_long(hex, "hex")
  plot <- .render_fusion(df, FALSE, paste("Slot", slot_id, "band", band),
                         paste("Fixed range", paste(spec$limits, collapse = " to "), unit)) +
    ggplot2::labs(title = if (native) "Conditional native band" else "Measured band")
  attr(plot, "hsa_provenance") <- record
  list(raster = grDevices::as.raster(hex), state = state, plot = plot,
       legend = list(limits = spec$limits, colours = spec$colours, states = spec$states,
                     unit = unit, support_scope = f$support_scope[i]), provenance = record)
}

#' @rdname hsa_display_spec
#' @export
hsa_event_view <- function(summary, spec, events = numeric(), max_gap = Inf) {
  .hsa_check_spec(spec)
  d <- summary
  if (!is.data.frame(d) || !nrow(d) || !is.numeric(d$time) ||
      !is.numeric(d$value) || !is.logical(d$valid) || !is.numeric(max_gap) ||
      length(max_gap) != 1L || is.na(max_gap) || max_gap <= 0 ||
      !is.numeric(events) || any(!is.finite(events))) cli::cli_abort("Invalid event series.")
  analysis <- attr(d, "analysis", exact = TRUE)
  if (!is.null(analysis$motion) || "motion_state" %in% names(d) ||
      !is.null(attr(d, "series_digest", exact = TRUE))) {
    check <- .hsa_reader_validator("hv_validate_series")
    if (!isTRUE(check(d))) cli::cli_abort("Invalid motion record.")
    max_gap <- min(max_gap, analysis$motion$max_gap)
  }
  .hsa_temporal_spec(analysis, analysis$unit, spec)
  for (field in intersect(c("sequence_id", "clock_id"), names(d))) {
    id <- unique(d[[field]])
    if (length(id) != 1L || anyNA(id) || !nzchar(trimws(as.character(id)))) {
      cli::cli_abort("Use a single identified sequence and clock.")
    }
  }
  t <- d$time
  keep <- d$valid %in% TRUE & is.finite(t) & is.finite(d$value)
  if ("state" %in% names(d)) keep <- keep & d$state %in% "present"
  if (!any(keep)) cli::cli_abort("No valid timed measurements.")
  segment <- if (is.null(d$segment)) rep(1L, nrow(d)) else d$segment
  boundary <- !keep[-1] | !keep[-nrow(d)] | diff(t) <= 0 | diff(t) > max_gap |
    segment[-1] != segment[-nrow(d)]
  if ("slot" %in% names(d)) {
    slot <- d$slot
    if (!is.numeric(slot) || any(!is.finite(slot) | slot < 1 |
                                 slot != floor(slot)) || any(diff(slot) <= 0)) {
      cli::cli_abort("Use ordered original slots.")
    }
    boundary <- boundary | diff(slot) != 1
  }
  if ("break_before" %in% names(d)) {
    if (!is.logical(d$break_before)) cli::cli_abort("Invalid clock breaks.")
    boundary <- boundary | !(d$break_before[-1] %in% FALSE)
  }
  d$run <- cumsum(c(TRUE, is.na(boundary) | boundary))
  shown <- d[keep,,drop = FALSE]
  lines <- shown[duplicated(shown$run) | duplicated(shown$run, fromLast = TRUE),,drop = FALSE]
  p <- ggplot2::ggplot(shown, ggplot2::aes(x = .data$time, y = .data$value, group = .data$run))
  if (all(c("lower","upper") %in% names(lines))) {
    if (any(lines$lower > lines$upper, na.rm = TRUE)) cli::cli_abort("Invalid interval.")
    p <- p + ggplot2::geom_ribbon(data = lines, ggplot2::aes(ymin = .data$lower,
              ymax = .data$upper), alpha = .2)
  }
  if (nrow(lines)) p <- p + ggplot2::geom_path(data = lines, colour = "#14617B", linewidth = .8)
  if (length(events)) p <- p + ggplot2::geom_vline(xintercept = events, linetype = 2)
  p <- p + ggplot2::geom_point(colour = "#173044", size = 2) + ggplot2::coord_cartesian(ylim = spec$limits) +
    ggplot2::labs(x = "Elapsed time (s)",
                  y = if (is.null(spec$unit)) analysis$unit else spec$unit,
                  subtitle = .hsa_temporal_scope(analysis),
                  caption = paste(sum(!keep), "excluded", if (sum(!keep) == 1) "observation" else "observations")) +
    ggplot2::theme_bw(base_size = 11) +
    ggplot2::theme(panel.grid.minor = ggplot2::element_blank())
  attr(p, "hsa_provenance") <- list(spec = spec, max_gap = max_gap, events = events,
                                     analysis = analysis, excluded = which(!keep),
                                     series_digest = attr(summary, "series_digest"))
  p
}

# Verify the portable native-v1 receipt without opening a device or SDK.
.hsa_native_support <- function(b) {
  p <- b$provenance
  f <- b$frames
  if (!identical(p$policy, "native") && is.null(p[["support"]]) &&
      is.null(p$support_digest) && is.null(f$support_scope) &&
      is.null(f$support_reason)) return(FALSE)
  evidence <- list(scope = "native", calibrated = FALSE, rule = "native-v1")
  quantity <- list(domain = "unknown", unit = "native", gain = NA_real_,
                   offset = NA_real_, applied = FALSE)
  key <- digest::digest(list(
    p$product, f$support_reason, f$frame_flags, f$slot, f$time,
    b$quality, b$valid, b$spatial, b$band_valid
  ), algo = "sha256", serializeVersion = 2L)
  if (!identical(p$policy, "native") || !identical(p[["support"]], evidence) ||
      !identical(f$support_scope, rep("native", nrow(f))) ||
      !is.character(f$support_reason) || anyNA(f$support_reason) ||
      any(!nzchar(f$support_reason)) || !identical(b$quantity, quantity) ||
      !identical(key, p$support_digest)) {
    cli::cli_abort("Missing or inconsistent native support. Read the original block again.")
  }
  TRUE
}

# A receipt must be verified before selecting any part of the source.
.hsa_reference_uncertainty <- function(b) {
  if (
    !"uncertainty" %in% names(b) &&
      !"calibration" %in% names(b$provenance) &&
      !"calibration_id" %in% names(b$frames)
  ) {
    return(NULL)
  }
  check <- .hsa_reference_validator()
  u <- b[["uncertainty"]]
  if (!isTRUE(check(b)) || !is.double(u) ||
        !identical(dim(u), dim(b$values))) {
    cli::cli_abort("Invalid reference calibration or uncertainty.")
  }
  u
}

.hsa_reference_validator <- function() {
  .hsa_reader_validator("hv_validate_calibration")
}

.hsa_reader_validator <- function(validator) {
  pkg <- "hypervideoR"
  if (!requireNamespace(pkg, quietly = TRUE) ||
      !validator %in% getNamespaceExports(pkg)) {
    cli::cli_abort("Update hypervideoR to verify the block receipt.")
  }
  getExportedValue(pkg, validator)
}
