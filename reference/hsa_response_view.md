# Display a fixed-grid temporal response

Use one fixed range across compatible windows and inspect support with a
second panel. The original hypervideoR receipt is checked on every call.
Row one is at the top. Coordinates refer to the selected grid. The
display performs no registration or calibration. A passing quality rule
alone cannot establish tissue identity, calibration or uncertainty.

## Usage

``` r
hsa_response_view(
  map,
  spec,
  metric = c("mean", "area", "peak", "peak_time", "coverage", "duration"),
  expected = NULL
)
```

## Arguments

- map:

  Unmodified result of `hypervideoR::hv_response_map()`.

- spec:

  Output of
  [`hsa_display_spec()`](https://cttir.github.io/hyperspectaculR/reference/hsa_display_spec.md).
  Use the measurement unit for mean or peak change, that unit followed
  by a space and `s` for signed area, `s` for duration or peak time, and
  `fraction` for coverage.

- metric:

  Which endpoint or support diagnostic to display. Peak time is in
  elapsed seconds from the source clock origin.

- expected:

  Optional product digest of the originating block.

## Value

A ggplot with display limits, coverage rule, grid, original frame and
support information available via
[`hsa_provenance()`](https://cttir.github.io/hyperspectaculR/reference/hsa_provenance.md).
Unsupported responses use the invalid colour. The coverage and duration
fields remain visible even below the inclusion threshold.

## Examples

``` r
if (requireNamespace("hypervideoR", quietly = TRUE) &&
    "hv_response_map" %in% getNamespaceExports("hypervideoR")) {
  h <- hypervideoR::hv_open(hypervideoR::hv_example())
  b <- tryCatch(hypervideoR::hv_read_block(h, bands = 7),
                finally = hypervideoR::hv_close(h))
  m <- hypervideoR::hv_response_map(b, 1, b$frames$time[c(1, 3)], .25)
  s <- hsa_display_spec(c(-250, 250), unit = "native", wavelength = 600)
  print(hsa_response_view(m, s))
}
```
