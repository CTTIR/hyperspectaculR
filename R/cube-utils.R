#' @keywords internal
#' @noRd
NULL

.validate_count <- function(x, arg, minimum = 1L,
                            call = rlang::caller_env()) {
  if (!is.numeric(x) || length(x) != 1L || !is.finite(x) ||
      x != floor(x) || x < minimum || x > .Machine$integer.max) {
    cli::cli_abort(
      "{.arg {arg}} must be one whole finite number greater than or equal to {minimum}.",
      call = call
    )
  }
  as.integer(x)
}

.validate_flag <- function(x, arg, call = rlang::caller_env()) {
  if (!is.logical(x) || length(x) != 1L || is.na(x)) {
    cli::cli_abort("{.arg {arg}} must be either {.val TRUE} or {.val FALSE}.",
                   call = call)
  }
  x
}

.validate_probs <- function(probs, call = rlang::caller_env()) {
  if (!is.numeric(probs) || length(probs) != 2L ||
      any(!is.finite(probs)) || probs[1] < 0 || probs[2] > 1 ||
      probs[1] >= probs[2]) {
    cli::cli_abort(
      "{.arg probs} must be two finite probabilities with 0 <= probs[1] < probs[2] <= 1.",
      call = call
    )
  }
  as.numeric(probs)
}

.validate_display_limits <- function(display_limits,
                                     call = rlang::caller_env()) {
  if (!is.numeric(display_limits) || length(display_limits) != 2L ||
      any(!is.finite(display_limits)) ||
      !(display_limits[1] < display_limits[2])) {
    cli::cli_abort(
      "{.arg display_limits} must be two increasing finite numbers.",
      call = call
    )
  }
  as.numeric(display_limits)
}

.validate_value_label <- function(value_label, call = rlang::caller_env()) {
  if (!is.character(value_label) || length(value_label) != 1L ||
      is.na(value_label) || !nzchar(value_label)) {
    cli::cli_abort("{.arg value_label} must be one non-empty string.", call = call)
  }
  value_label
}

.palette_names <- c("viridis", "magma", "inferno", "plasma", "cividis", "mako",
                    "rocket", "turbo")

# Resolve a palette request to its full name before any calculation, so that
# an invalid name fails early and provenance records the palette actually
# drawn. Unambiguous abbreviations stay accepted, as with match.arg().
.resolve_palette <- function(palette, arg = "palette",
                             call = rlang::caller_env()) {
  if (is.null(palette)) return(.palette_names[1L])
  matched <- if (is.character(palette) && length(palette) == 1L &&
                 !is.na(palette)) {
    pmatch(palette, .palette_names)
  } else {
    NA_integer_
  }
  if (is.na(matched)) {
    choices <- .palette_names
    cli::cli_abort(c(
      "{.arg {arg}} must be one palette name.",
      "i" = "Available palettes: {.val {choices}}."
    ), call = call)
  }
  .palette_names[matched]
}

# Characters per label line that fit beside a fixed-aspect image panel on a
# default-size device (about 7 by 5 inches). The panel narrows with the
# column-to-row ratio, so wide fixed line lengths ran past its edge.
.label_width <- function(dimensions, scale = 1, minimum = 36L,
                         maximum = 110L) {
  aspect <- dimensions[2L] / dimensions[1L]
  as.integer(floor(scale * min(maximum, max(minimum, 56 * aspect))))
}

# A cube may carry narrower per-band support than its spatial mask.
.cube_support <- function(m, d, mask) {
  valid <- m[["sample_valid"]]
  if (!is.null(valid) && (!is.logical(valid) || !identical(unname(dim(valid)), d))) {
    cli::cli_abort("Invalid sample support.")
  }
  h <- m[["hypermodR"]]
  qc <- h[["hv_qc"]]
  if (!is.null(qc)) {
    if (!is.logical(qc$valid) || !identical(unname(dim(qc$valid)), c(d, 1L)) ||
        !is.logical(qc$spatial) || !identical(unname(dim(qc$spatial)), c(d[1:2], 1L)) ||
        !is.logical(qc$band_valid) || !identical(unname(dim(qc$band_valid)), c(d[3], 1L))) {
      cli::cli_abort("Incompatible spectral block support.")
    }
    block <- array(qc$valid, d)
    for (i in seq_len(d[3])) block[,,i] <- block[,,i] & qc$band_valid[i, 1L]
    valid <- if (is.null(valid)) block else valid & block
    spatial <- matrix(qc$spatial %in% TRUE, d[1], d[2])
    mask <- if (is.null(mask)) spatial else mask & spatial
  }
  if (!is.null(h$native_band_map$valid)) {
    map <- h$native_band_map
    idx <- match(h$sorted_to_native, map$native_index)
    if (!is.logical(map$valid) || anyNA(idx) || length(idx) != d[3] ||
        anyDuplicated(idx) || anyDuplicated(map$native_index)) {
      cli::cli_abort("Incompatible companion band support.")
    }
    if (is.null(valid)) valid <- array(TRUE, d)
    for (i in seq_len(d[3])) valid[,,i] <- valid[,,i] & map$valid[idx[i]]
  }
  if (identical(m[["source"]], "Cubert")) {
    if (!identical(m[["quality_policy"]], "exploratory") &&
        (!isTRUE(m[["frame_flags"]] == 0) || is.null(m[["native_quality"]]) ||
         (!is.null(m[["stored_flags"]]) && !isTRUE(m[["stored_flags"]] == 0)))) {
      cli::cli_abort("Cubert quality is unresolved. Review the original acquisition.")
    }
    for (field in c("native_quality", "stored_quality")) {
      q <- m[[field]]
      if (is.null(q)) next
      if (!is.numeric(q) || !identical(unname(dim(q)), d[1:2])) {
        cli::cli_abort("Incompatible Cubert quality plane.")
      }
      clear <- !is.na(q) & q == 0
      mask <- if (is.null(mask)) clear else mask & clear
    }
  }
  list(mask = mask, valid = valid)
}

# Accept an hsi_cube without requiring hyperspectR to be installed.
.as_cube <- function(x, arg = rlang::caller_arg(x), call = rlang::caller_env()) {
  is_hsi <- inherits(x, "hsi_cube")
  if (is_hsi) {
    if (!is.list(x)) {
      cli::cli_abort("{.arg {arg}} is an {.cls hsi_cube} but is not a list.",
                     call = call)
    }
    data <- x[["data", exact = TRUE]]
    if (is.null(data)) {
      cli::cli_abort("{.arg {arg}} is an {.cls hsi_cube} but lacks {.field data}.",
                     call = call)
    }
    wavelengths <- x[["wavelengths", exact = TRUE]]
    if (is.null(wavelengths)) wavelengths <- attr(data, "wavelengths", exact = TRUE)
    mask <- x[["mask", exact = TRUE]]
    if (is.null(mask)) mask <- attr(data, "mask", exact = TRUE)
  } else if (is.array(x)) {
    data <- x
    wavelengths <- attr(x, "wavelengths", exact = TRUE)
    mask <- attr(x, "mask", exact = TRUE)
  } else {
    cli::cli_abort(c(
      "{.arg {arg}} must be an {.cls hsi_cube} or a numeric 3-D array.",
      "x" = "Got {.cls {class(x)}}."
    ), call = call)
  }

  d <- unname(dim(data))
  if (!is.array(data) || length(d) != 3L) {
    cli::cli_abort("{.arg {arg}} must be an {.cls hsi_cube} or a numeric 3-D array.",
                   call = call)
  }
  if (!typeof(data) %in% c("integer", "double") || is.complex(data)) {
    cli::cli_abort("The data in {.arg {arg}} must be a real numeric array.",
                   call = call)
  }
  if (any(d <= 0L)) {
    cli::cli_abort("Every dimension of {.arg {arg}} must be positive.", call = call)
  }

  m <- if (is_hsi && is.list(x[["metadata"]])) x[["metadata"]]
  if (identical(m[["wavelengths_known"]], FALSE)) wavelengths <- NULL
  has_wavelengths <- !is.null(wavelengths)
  if (has_wavelengths) {
    if (!is.numeric(wavelengths) || !is.null(dim(wavelengths)) ||
        length(wavelengths) != d[3L] ||
        any(!is.finite(wavelengths)) || anyDuplicated(wavelengths) ||
        any(diff(wavelengths) <= 0)) {
      cli::cli_abort(
        "The wavelength metadata for {.arg {arg}} must be a finite, unique, strictly increasing numeric vector with one value per band.",
        call = call
      )
    }
    coordinates <- as.numeric(wavelengths)
    coordinate_kind <- "wavelength"
  } else {
    coordinates <- seq_len(d[3L])
    coordinate_kind <- "band_index"
  }

  if (!is.null(mask)) {
    if (!is.logical(mask) || !is.matrix(mask) ||
        !identical(unname(dim(mask)), d[1:2]) || anyNA(mask)) {
      cli::cli_abort(
        "The spatial {.field mask} for {.arg {arg}} must be a logical matrix matching rows and columns, without missing values.",
        call = call
      )
    }
  }

  support <- .cube_support(m, d, mask)
  list(
    data = data,
    valid = support$valid,
    coordinates = coordinates,
    wavelengths = coordinates,
    coordinate_kind = coordinate_kind,
    has_wavelengths = has_wavelengths,
    mask = support$mask
  )
}

.cube_band <- function(cube, band, call = rlang::caller_env()) {
  nb <- dim(cube$data)[3L]
  if (!is.numeric(band) || length(band) != 1L || !is.finite(band) ||
      band != floor(band) || band < 1L || band > nb) {
    cli::cli_abort("{.arg band} must be one whole index in 1:{nb}.", call = call)
  }
  d <- dim(cube$data)
  out <- cube$data[, , as.integer(band), drop = FALSE]
  dim(out) <- d[1:2]
  out[!is.finite(out)] <- NA_real_
  if (!is.null(cube$mask)) out[!cube$mask] <- NA_real_
  if (!is.null(cube$valid)) out[!cube$valid[,,band] %in% TRUE] <- NA_real_
  out
}

.cube_info <- function(cube) {
  d <- unname(dim(cube$data))
  list(
    dimensions = c(rows = d[1L], columns = d[2L], bands = d[3L]),
    coordinate_kind = cube$coordinate_kind,
    coordinates = cube$coordinates,
    excluded_spatial = if (is.null(cube$mask)) 0L else as.integer(sum(!cube$mask))
  )
}

.rescale_affine <- function(x, limits) {
  width <- limits[2L] - limits[1L]
  if (is.finite(width)) return((x - limits[1L]) / width)
  scale <- max(abs(limits))
  lo <- limits[1L] / scale
  hi <- limits[2L] / scale
  (x / scale - lo) / (hi - lo)
}

.scale_rescaler <- function(x, to = c(0, 1),
                            from = range(x, na.rm = TRUE)) {
  scaled <- .rescale_affine(x, from)
  if (identical(to, c(0, 1))) return(scaled)
  to[1L] + scaled * (to[2L] - to[1L])
}

# Scale tiny interpolation brackets by an exact power of two so their two
# weighted terms are not rounded to subnormal precision before being added.
.stable_interpolate <- function(left, right, weight) {
  result <- (1 - weight) * left + weight * right
  left <- rep_len(left, length(result))
  right <- rep_len(right, length(result))
  magnitude <- pmax(abs(left), abs(right))
  tiny <- magnitude > 0 & magnitude <= .Machine$double.xmin
  if (any(tiny)) {
    weight <- rep_len(weight, length(result))
    result[tiny] <- ((1 - weight[tiny]) * (left[tiny] / .Machine$double.xmin) +
      weight[tiny] * (right[tiny] / .Machine$double.xmin)) * .Machine$double.xmin
  }
  result
}

# Type-7 sample quantile, the default of stats::quantile(): with
# h = (n - 1) p + 1 and j = floor(h), Q(p) = (1 - (h - j)) x[j] + (h - j) x[j + 1],
# that is p(k) = (k - 1) / (n - 1) ("Type 7" in ?stats::quantile).
# Hyndman, R. J. & Fan, Y. (1996). Sample quantiles in statistical packages.
# The American Statistician 50(4), 361-365, Definition 7.
# https://doi.org/10.1080/00031305.1996.10473566
#
# Callers supply finite observations and validated probabilities. Keep the
# standard type-7 path unless a requested bracket needs tiny-value arithmetic;
# do not rescale a mixed tiny/ordinary population as a whole.
.quantile_type7 <- function(x, probs) {
  result <- stats::quantile(x, probs = probs, type = 7L, names = FALSE)
  possible <- which(abs(result) <= .Machine$double.xmin)
  if (!length(possible)) return(result)
  index <- 1 + (length(x) - 1) * probs[possible]
  lower <- floor(index)
  upper <- ceiling(index)
  ordered <- sort(x, partial = unique(c(lower, upper)))
  left <- ordered[lower]
  right <- ordered[upper]
  tiny <- pmax(abs(left), abs(right)) <= .Machine$double.xmin
  if (any(tiny)) {
    result[possible[tiny]] <- .stable_interpolate(left[tiny], right[tiny],
                                                 index[tiny] - lower[tiny])
  }
  result
}

# Type-7 quantiles of every row of a complete finite matrix. Each row is
# ordered once and interpolated exactly as .quantile_type7() does for one
# vector, so the results are identical without one quantile call per pixel.
# Rows are processed in blocks to bound the memory of the ordering step.
.row_quantiles_type7 <- function(values, probs, block_cells = 4e6) {
  rows <- nrow(values)
  n <- ncol(values)
  result <- matrix(NA_real_, rows, length(probs))
  if (!rows) return(result)
  index <- 1 + (n - 1) * probs
  lower <- floor(index)
  upper <- ceiling(index)
  weight <- index - lower
  block_rows <- max(1L, as.integer(block_cells %/% n))
  for (start in seq.int(1L, rows, by = block_rows)) {
    block <- seq.int(start, min(rows, start + block_rows - 1L))
    chunk <- values[block, , drop = FALSE]
    size <- length(block)
    ordered <- matrix(chunk[order(rep(seq_len(size), times = n), chunk)],
                      nrow = size, byrow = TRUE)
    for (k in seq_along(probs)) {
      left <- ordered[, lower[k]]
      right <- ordered[, upper[k]]
      quantile <- left
      between <- weight[k] > 0 & right != left
      quantile[between] <- (1 - weight[k]) * left[between] +
        weight[k] * right[between]
      tiny <- abs(quantile) <= .Machine$double.xmin &
        pmax(abs(left), abs(right)) <= .Machine$double.xmin
      if (any(tiny)) {
        quantile[tiny] <- .stable_interpolate(left[tiny], right[tiny],
                                              weight[k])
      }
      result[block, k] <- quantile
    }
  }
  result
}

# Rescale finite observations to [0, 1] using a stated contrast stretch.
.stretch <- function(x, method = c("percentile", "range", "none"),
                     probs = c(0.02, 0.98), display_limits = c(0, 1),
                     call = rlang::caller_env()) {
  method <- match.arg(method)
  probs <- .validate_probs(probs, call = call)
  display_limits <- .validate_display_limits(display_limits, call = call)
  if (!typeof(x) %in% c("integer", "double") || is.complex(x)) {
    cli::cli_abort("The values to display must be real numeric data.",
                   call = call)
  }

  valid <- is.finite(x)
  finite <- x[valid]
  if (!length(finite)) {
    cli::cli_abort(c(
      "The rendered quantity contains no finite values.",
      "i" = "Every pixel is masked, nonfinite or has an incomplete spectrum."
    ), call = call)
  }
  out <- x
  out[!valid] <- NA_real_
  fallback <- NULL

  if (identical(method, "none")) {
    if (any(finite < display_limits[1L] | finite > display_limits[2L])) {
      span <- format(range(finite), digits = 4)
      cli::cli_abort(c(
        "Finite values must lie within {.arg display_limits} when {.arg stretch} is {.val none}.",
        "x" = "The finite values span [{span[1L]}, {span[2L]}]."
      ), call = call)
    }
    limits <- display_limits
    effective <- "none"
    clipped_below <- 0L
    clipped_above <- 0L
    output_domain <- display_limits
  } else {
    limits <- if (identical(method, "percentile")) {
      .quantile_type7(finite, probs)
    } else {
      range(finite)
    }
    effective <- method
    if (identical(method, "percentile") && limits[1L] == limits[2L]) {
      limits <- range(finite)
      effective <- "range"
      fallback <- "percentile limits collapsed; used the full finite range"
    }
    clipped_below <- as.integer(sum(finite < limits[1L]))
    clipped_above <- as.integer(sum(finite > limits[2L]))
    if (limits[1L] == limits[2L]) {
      out[valid] <- 0
    } else {
      out[valid] <- pmin(pmax(.rescale_affine(finite, limits), 0), 1)
    }
    output_domain <- c(0, 1)
  }

  list(
    values = out,
    limits = as.numeric(limits),
    requested_method = method,
    effective_method = effective,
    fallback = fallback,
    probs = probs,
    quantile_type = 7L,
    clipped_below = clipped_below,
    clipped_above = clipped_above,
    finite_count = as.integer(length(finite)),
    excluded_count = as.integer(length(x) - length(finite)),
    display_limits = output_domain
  )
}

.as_long <- function(m, value = "value") {
  d <- dim(m)
  if (length(d) != 2L) {
    cli::cli_abort("Internal image data must be a matrix.", .internal = TRUE)
  }
  out <- data.frame(
    x = rep(seq_len(d[2L]), each = d[1L]),
    y = rep(seq_len(d[1L]), times = d[2L]),
    v = as.vector(m)
  )
  names(out)[3L] <- value
  out
}
