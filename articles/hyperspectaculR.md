# Compositions with inspectable spectral quantities

![hyperspectaculR logo](figures/logo.svg)![hyperspectaculR
logo](figures/logo-dark.svg)

The Zenodo DOI `10.5281/zenodo.21889974` is reserved for
`hyperspectaculR` and will resolve after publication.

**CTTIR · Hyperspectral imaging** ·
[hyperspectaculR](https://github.com/CTTIR/hyperspectaculR) ·
[Suite](https://github.com/CTTIR/hyperloom)

Construct a synthetic composition and examine the bands selected for its
calculation. Then compare fixed display limits across time while keeping
gaps visible.

hyperspectaculR creates compositions and descriptive summaries from an
`hsi_cube` or real numeric `(rows, cols, bands)` array. Reading
recordings and calibration happen upstream. The default label is **input
value**: a range such as 0–1 does not establish calibrated reflectance.
These plots do not support physiological inference.

## Inputs and missing observations

``` r

cube <- hsa_demo_cube(rows = 24, cols = 32, bands = 12, seed = 42)
cube$mask <- matrix(TRUE, 24, 32)
cube$mask[1:3, ] <- FALSE
cube$data[10, 10, 2] <- Inf
cube$data[11, 10, 3] <- NA_real_
```

A mask must be a logical spatial matrix without missing entries. `FALSE`
excludes a pixel; nonfinite observations are excluded separately.
Wavelength metadata must be a numeric vector containing one strictly
increasing finite wavelength in nm per band. An `hsi_cube` uses the
exact field names `data`, `wavelengths` and `mask`; abbreviated names
are not accepted. Arrays can carry `mask` and `wavelengths` attributes.
Without wavelengths the coordinates are **band indices**; physical
selection and slopes require nm.

``` r

by_index <- cube$data
attr(by_index, "mask") <- cube$mask
hsa_spectral_density(by_index, nbins = 32)
```

![Histogram of finite synthetic pixel values across 12 band indices,
with binned means and pixel
envelopes.](hyperspectaculR_files/figure-html/index-density-1.png)

## Selection and display domains

``` r

p <- hsa_mandala(cube, n_rings = 8, sampling = "wavelength")
p
```

![Eight-ring synthetic mandala with wavelength-based band selection;
masked and nonfinite selected pixels are
excluded.](hyperspectaculR_files/figure-html/mandala-1.png)

``` r

hsa_provenance(p)$selection$ring_band_indices
#> [1]  1  3  4  6  7  9 10 12
```

Default mandala targets are linear in band index. Physical targets are
equally spaced in nm and select nearest measured bands, with ties
towards shorter wavelengths. Repeated selections and empty rings
preserve geometry; the full selection is in provenance. Unequal ring
areas are a spatial composition, not a spectral distribution estimate.
One ring selects the first band.

``` r

strict <- hsa_fusion(cube)
available <- hsa_fusion(cube, red = 9:12, green = 5:8, blue = 1:4,
                        missing = "available")
available
#> Warning: Removed 96 rows containing missing values or values outside the scale range
#> (`geom_raster()`).
```

![Synthetic RGB fusion from three contiguous band groups, using finite
available contributors and a shared spatial
mask.](hyperspectaculR_files/figure-html/fusion-1.png)

``` r

hsa_provenance(available)$missingness$contributors
#> $red
#> $red$selected_bands
#> [1] 4
#> 
#> $red$minimum
#> [1] 0
#> 
#> $red$maximum
#> [1] 4
#> 
#> $red$complete_pixels
#> [1] 672
#> 
#> $red$no_contributor_pixels
#> [1] 96
#> 
#> 
#> $green
#> $green$selected_bands
#> [1] 4
#> 
#> $green$minimum
#> [1] 0
#> 
#> $green$maximum
#> [1] 4
#> 
#> $green$complete_pixels
#> [1] 672
#> 
#> $green$no_contributor_pixels
#> [1] 96
#> 
#> 
#> $blue
#> $blue$selected_bands
#> [1] 4
#> 
#> $blue$minimum
#> [1] 0
#> 
#> $blue$maximum
#> [1] 4
#> 
#> $blue$complete_pixels
#> [1] 670
#> 
#> $blue$no_contributor_pixels
#> [1] 96
```

All default RGB groups are disjoint contiguous index thirds, high bands
to red, even with `by = "wavelength"`. Explicit groups must all be
supplied. They may overlap between channels; duplicates within a group
are errors. A one-band explicit fusion is supported. Wavelength targets
must be in range and resolve to distinct bands within each group:

``` r

hsa_provenance(hsa_fusion(cube, red = c(545, 555), green = c(525, 535),
                          blue = c(500, 510), by = "wavelength"))$selection
#> $by
#> [1] "wavelength"
#> 
#> $default
#> [1] FALSE
#> 
#> $red
#> $red$requested
#> [1] 545 555
#> 
#> $red$indices
#> [1] 10 12
#> 
#> $red$coordinates
#> [1] 545 555
#> 
#> 
#> $green
#> $green$requested
#> [1] 525 535
#> 
#> $green$indices
#> [1] 6 8
#> 
#> $green$coordinates
#> [1] 525 535
#> 
#> 
#> $blue
#> $blue$requested
#> [1] 500 510
#> 
#> $blue$indices
#> [1] 1 3
#> 
#> $blue$coordinates
#> [1] 500 510
```

`missing = "propagate"` requires every selected band. `"available"`
averages finite contributors separately by channel, still requiring all
three channels to have a contribution. It changes the contributing
population and records each channel’s selected-band count,
minimum/maximum contributors, complete-pixel count and
no-contributor-pixel count. Per-pixel contributor counts are not
retained. Missing RGB values are transparent.

``` r

complete <- sum(is.finite(strict$data$raw_b))
partial <- sum(is.finite(available$data$raw_b))
if (partial - complete != 2) cli::cli_abort("Unexpected RGB coverage.")
c(complete = complete, available = partial)
#>  complete available 
#>       670       672
```

``` r

p <- hsa_mandala(cube, n_rings = 8, stretch = "none",
                 display_limits = c(-1, 1))
hsa_provenance(p)$enhancement
#> $limits
#> [1] -1  1
#> 
#> $requested_method
#> [1] "none"
#> 
#> $effective_method
#> [1] "none"
#> 
#> $fallback
#> NULL
#> 
#> $probs
#> [1] 0.02 0.98
#> 
#> $quantile_type
#> [1] 7
#> 
#> $clipped_below
#> [1] 0
#> 
#> $clipped_above
#> [1] 0
#> 
#> $finite_count
#> [1] 672
#> 
#> $excluded_count
#> [1] 96
#> 
#> $display_limits
#> [1] -1  1
```

Range and type-7 percentile stretches map to `[0, 1]`. A collapsed
percentile interval falls back to the finite range; constants map to the
dark endpoint. `"none"` preserves raw values and requires them to fit
the fixed domain. The record includes requested/effective method,
fallback, raw endpoints and clipping/exclusion counts. Plot data keep
`raw_value` (or raw RGB channels).

``` r

changed <- p + ggplot2::labs(title = "Selected spatial scene") +
  ggplot2::theme(plot.title = ggplot2::element_text(size = 16))
identical(hsa_provenance(p), hsa_provenance(changed))
#> [1] TRUE
```

Provenance describes the original rendering. Ordinary theme/lab
additions preserve it; arbitrary later plot edits are not recalculated.
Inspect each component before patchwork composition. The accessor
rejects a combined patchwork. Records contain no source cube or
arbitrary input metadata.

## Composing publication panels

A caption that fits a standalone figure can overlap its neighbour when
the figure becomes a narrow panel. Choose the final output size before
composing, and rewrap the displayed labels for the available width. Keep
the full original-rendering records on the individual components. This
two-column example uses the optional `patchwork` package and a 7.2 by
5.4 inch figure:

``` r

wrap_label <- function(label, width) {
  paste(strwrap(gsub("\n", " ", label, fixed = TRUE), width = width),
        collapse = "\n")
}
originals <- list(
  hsa_mandala(cube, n_rings = 8, interpolate = FALSE),
  hsa_fusion(cube, interpolate = FALSE)
)
components <- lapply(originals, function(plot) {
  plot + ggplot2::labs(
    subtitle = wrap_label(plot$labels$subtitle, 43),
    caption = wrap_label(plot$labels$caption, 53)
  ) + ggplot2::theme(plot.caption = ggplot2::element_text(hjust = 0))
})
if (!identical(lapply(components, hsa_provenance),
                 lapply(originals, hsa_provenance))) {
  cli::cli_abort("Rewrapping changed original provenance.",
                 class = "hsa_example_provenance_error")
}
combined <- patchwork::wrap_plots(components, ncol = 2) +
  patchwork::plot_annotation(theme = hsa_theme())
combined
#> Warning: Removed 98 rows containing missing values or values outside the scale range
#> (`geom_raster()`).
```

![Side-by-side synthetic mandala and RGB fusion with separately wrapped
subtitles and captions for a 7.2 by 5.4 inch
layout.](hyperspectaculR_files/figure-html/composition-1.png)

Export with the same dimensions, for example
`ggplot2::ggsave("spectral-panels.png", combined, width = 7.2, height = 5.4, dpi = 300)`.
The character widths above suit this example; longer labels, another
font or a different panel width require a fresh visual check. Inspect
`hsa_provenance(components[[1]])` or the second component for
calculation details; the combined patchwork intentionally has no single
provenance record.

## Compare observations across time

A change between spectral bands is different from a change between
acquisitions. For a time trace, supply elapsed seconds and an explicit
validity flag for each observation. The synthetic example includes one
invalid sample and a prolonged interval before the last pair of
measurements.

``` r

trace <- data.frame(
  time = c(0, .1, .2, .3, .4, 1.9, 2),
  value = c(.2, .3, .4, .45, .55, .7, .65),
  valid = c(TRUE, TRUE, FALSE, TRUE, TRUE, TRUE, TRUE)
)
spec <- hsa_display_spec(c(0, 1), unit = "fraction")
curve <- hsa_event_view(trace, spec, max_gap = .5)
curve
```

![Three separate runs of synthetic values with breaks at an invalid
observation and a long
interval.](hyperspectaculR_files/figure-html/elapsed-gaps-1.png)

``` r

hsa_provenance(curve)$excluded
#> [1] 3
```

The half-second limit belongs to this demonstration. Select it from the
acquisition protocol for real data. For recorded images, use
`hsa_render_frame(block, spec, slot_id = 2L)` with the original slot
identifier and a block containing that slot. Keep the same specification
when comparing frames with compatible units and wavelengths. See
[recorded
replay](https://github.com/CTTIR/hypervideoR/blob/main/vignettes/recorded-replay.Rmd)
for the source of a checked block.

## A moving target on one colour scale

A bright area moves across the field while a narrow strip at the top
loses support. The synthetic block has three observations at unequal
intervals. The two corners have the same intensity in every frame. They
provide a control for accidental changes in contrast. Slot 17 has an
excluded strip and an area with unknown quality.

``` r

yy <- row(matrix(0, 40, 56))
xx <- col(yy)
slots <- c(11L, 17L, 25L)
times <- c(0, .35, 1.1)
dims <- c(40, 56, 1, 3)
signal <- array(.15, dims)
for (i in seq_along(slots)) {
  radius <- (xx - c(11, 23, 45)[i])^2 + (yy - 21)^2
  signal[,,1,i] <- .15 + .72 * exp(-radius / 90)
}
signal[1, c(1, 56), 1, ] <- .15
scene <- list(
  values = signal, valid = array(TRUE, dims),
  spatial = array(TRUE, dims[c(1, 2, 4)]), band_valid = matrix(TRUE, 1, 3),
  frames = data.frame(slot = slots, frame_id = paste0("toy", slots), time = times),
  bands = data.frame(wavelength = 550, native_index = 1L),
  quantity = list(unit = "fraction"),
  geometry = list(origin = c(0, 0), transform = diag(3)),
  provenance = list(interpretation = "synthetic", product = "moving target")
)
scene$spatial[3:5, 5:32, 2] <- FALSE
scene$valid[10:17, 44:51, 1, 2] <- NA
fixed <- hsa_display_spec(c(0, 1), wavelength = 550, unit = "fraction")
views <- lapply(slots, function(i) hsa_render_frame(scene, fixed, slot_id = i))
used <- vapply(views, function(v) v$provenance$usable, numeric(1))
if (!all(used == c(2240, 2092, 2240)) ||
    !identical(views[[1]]$raster[1, 1], views[[2]]$raster[1, 1])) {
  cli::cli_abort("The fixed-scale control or the retained area changed.")
}
data.frame(slot = slots, seconds = times, usable = used)
#>   slot seconds usable
#> 1   11    0.00   2240
#> 2   17    0.35   2092
#> 3   25    1.10   2240
```

``` r

tiles <- do.call(rbind, lapply(seq_along(views), function(i) {
  data.frame(x = as.vector(xx), y = as.vector(yy),
    colour = as.vector(as.matrix(views[[i]]$raster)),
    label = sprintf("Slot %d   /   %.2f s", slots[i], times[i]))
}))
# Raster storage and R matrix storage use different traversal orders.
strip <- tiles$x %in% 5:32 & tiles$y %in% 3:5 & grepl("Slot 17", tiles$label)
if (!all(tiles$colour[strip] == fixed$states["invalid"])) {
  cli::cli_abort("The excluded strip moved during rendering.")
}
ggplot2::ggplot(tiles, ggplot2::aes(x, y, fill = colour)) +
  ggplot2::geom_raster() + ggplot2::scale_fill_identity() +
  ggplot2::scale_y_reverse() + ggplot2::coord_fixed(expand = FALSE) +
  ggplot2::facet_wrap(~label, nrow = 1) + hsa_theme() +
  ggplot2::labs(title = "Movement at 550 nm",
    subtitle = "Fixed range 0 to 1   ·   Magenta excluded   ·   Grey unknown",
    caption = "Synthetic fractional values   /   No spatial registration")
```

![Three synthetic 550 nm frames share a fixed colour scale. The bright
peak moves right. The middle image has a magenta excluded strip and a
grey unknown patch.](hyperspectaculR_files/figure-html/time-strip-1.png)

All three panels use the same palette and limits. Compare the
coordinates of the peak, then the background. A fixed detector pixel
samples different parts of the moving target. Comparing the same tissue
over time would require registration with an independently assessed
error.

For a TIVITA scan with an unverified wavelength axis, keep the image in
band-index coordinates. The following control removes the physical axis
and excludes one sample at a single band. A whole-pixel mask would erase
eleven other observations.

``` r

scan <- cube
scan$metadata$wavelengths_known <- FALSE
scan$metadata$sample_valid <- array(TRUE, dim(scan$data))
scan$metadata$sample_valid[7, 6, 4] <- NA
check <- hsa_provenance(hsa_spectral_density(scan))
if (!identical(check$cube$coordinate_kind, "band_index") ||
    check$missingness$excluded_support[4] != 1) {
  cli::cli_abort("The nominal axis or sample exclusions were lost.")
}
data.frame(band = 1:4, eligible = check$missingness$eligible[1:4],
           nonfinite = check$missingness$nonfinite[1:4])
#>   band eligible nonfinite
#> 1    1      672         0
#> 2    2      672         1
#> 3    3      672         1
#> 4    4      671         0
```

A checked reference block requires the matching hypervideoR validator.
For those frames, inspect `view$provenance$uncertainty` on the selected
plane alongside the validity states. Clipping a display colour has no
effect on measurement uncertainty.

## Read a change map alongside its time coverage

The synthetic target moves through a pulse. At a fixed pixel, a large
mean change can reflect either the pulse or the target entering the
field. Use the first three observed samples as a baseline. Each eligible
pair contributes a trapezoid weighted by its measured duration. The
default requires every response interval. The first map shows mean
change and uses magenta for unsupported locations. The second shows the
fraction of response time actually covered, including zero support.

``` r

video_ready <- requireNamespace("hypervideoR", quietly = TRUE) &&
  "hv_response_map" %in% getNamespaceExports("hypervideoR")
```

``` r

h <- hypervideoR::hv_open(hypervideoR::hv_example())
b <- tryCatch(hypervideoR::hv_read_block(h, bands = 7),
              finally = hypervideoR::hv_close(h))
m <- hypervideoR::hv_response_map(
  b, band = 1, baseline = b$frames$time[c(1, 3)], max_gap = .25
)
signal_spec <- hsa_display_spec(c(-250, 250), unit = "native", wavelength = 600)
support_spec <- hsa_display_spec(c(0, 1), unit = "fraction")
signal <- hsa_response_view(m, signal_spec, expected = b$provenance$product)
signal
hsa_response_view(m, support_spec, metric = "coverage")
hsa_provenance(signal)[c("usable", "clipped", "ineligible")]
```

Use a recent **hypervideoR** with `hv_response_map()` to run these
chunks. For area use `unit = "native s"` on this example. For peak time
use `unit = "s"`. An isolated maximum between unsupported intervals
contributes to neither area nor peak. Do not equate any fixed coordinate
with a tracked tissue location. When following a region, use
[`hsa_event_view()`](https://cttir.github.io/hyperspectaculR/reference/hsa_display_spec.md)
on the intact proposed trajectory and inspect the motion independently.

## Exact density populations

``` r

density <- hsa_spectral_density(cube, nbins = 32, limits = c(.1, .6),
                                normalise = "band", show_limits = TRUE)
density
```

![Per-band retained shares for synthetic values from 0.1 to 0.6, with
binned means, pixel envelopes and global raw-value percentile
references.](hyperspectaculR_files/figure-html/density-1.png)

``` r

accounting <- hsa_provenance(density)$missingness
with(accounting, all(finite == below + kept + above))
#> [1] TRUE
with(accounting, all(eligible == finite + nonfinite))
#> [1] TRUE
```

Limits include both endpoints, with right-closed interior bins. Outside
values are dropped, not clipped. Band shares divide by retained counts.
Empty bands have missing shares and gaps in the overlays. White binned
means and 5–95% pixel envelopes describe retained populations, not
confidence intervals. The gold lines are based on the global set of
eligible finite raw observations, including those outside the histogram
limits. They are distinct from the limits used for image enhancement.
Automatic limits use type-7 0.1–99.9% quantiles, with a disclosed
finite-range or constant padding fallback. Irregular wavelengths have
midpoint rectangle boundaries; single-band density discloses a width-one
fallback. Raw `H`, breaks, references and accounting remain inspectable
in the enhancement record.

## Sampling and experimental summaries

For adjacent measured values, total variation is
`V = sum(abs(diff(x)))`; default mean step is `V/(B-1)` in input-value
units per measured step. `normalization = "wavelength_span"` computes
`V/L` in input value per nm. A rise from 0 to 1 across 400 nm has mean
steps 0.5 and 0.2 at three and six samples, while both physical slopes
equal 0.0025 per nm. Physical units define the quantity; they do not
correct missing peaks, noise or unequal sampling.

``` r

example <- structure(list(data = array(c(0, 2, 2), c(1, 1, 3)),
                          wavelengths = c(500, 501, 505)), class = "hsi_cube")
hsa_spectral_flux(example, normalization = "wavelength_span")$data$raw_value
#> [1] 0.4
hsa_spectral_gradient(example)$data$raw_value
#> [1] 0.8944272
hsa_spectral_gradient(cube)
```

![Nonnegative RMS spectral slope of the synthetic cube in input value
per nm; masked and incomplete spectra are
transparent.](hyperspectaculR_files/figure-html/slopes-1.png)

The independently verified values are 0.4 and approximately 0.894427 per
nm. Experimental RMS slope is `G = sqrt(sum(h * (diff(x)/h)^2)/L)` for
wavelength intervals `h`. It is nonnegative, loses derivative sign, and
is not a spatial gradient or uncertainty. Short intervals amplify noise.
On a flat signal with independent noise SD `sigma`,
`E[G^2] = 2 * sigma^2 / L * sum(1/h)`; increasing band count may
increase this quantity. No smoothing or noise correction is applied.
Both physical slopes bridge unobserved intervals with straight lines;
interpolating extra points does not reconstruct absent information.

``` r

hsa_spectral_quartiles(cube)
```

![Synthetic within-pixel 25th percentile, median and 75th percentile
panels with one shared display scale; complete spectra are
required.](hyperspectaculR_files/figure-html/quartiles-1.png)

``` r

quartile_example <- array(c(0, 1, 4, 9), c(1, 1, 4))
hsa_spectral_quartiles(quartile_example)$data$raw_value
#> [1] 0.75 2.50 5.25
```

Type-7 quartiles are `(0.75, 2.5, 5.25)`. Permuting the bands preserves
them but can change flux. These experimental panels weight measured
bands equally, discard order and depend on sampling density. They are
not uncertainty intervals. All three panels share complete-spectrum
validity and one pooled stretch/domain/legend. A single band gives
identical panels. Experimental summaries offer descriptive comparisons,
without universal instrument or sampling comparability.

## Migration from 0.1.0

Masked/nonfinite pixels, dark endpoints, fusion thirds, raw domains,
density geometry and retained counts can change visible output. Missing
wavelengths are now labelled as indices. New exports include provenance,
RMS slope and quartiles. Existing argument order and `normalise` remain
supported; conflicting explicit `normalise`/`normalization` values
error. Malformed metadata, fractional or out-of-range indices, duplicate
within-group selections, incomplete RGB requests, invalid
counts/probabilities and raw values outside the display domain now fail
explicitly. Entirely invalid outputs fail instead of producing an
apparently measured blank image.
