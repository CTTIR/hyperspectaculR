# Fixed-scale rendering of checked spectral blocks

Share one display specification across all frames of a comparison. The
band index refers to a column of the selected band table. Missing times
remain missing. This interface performs no calibration or registration.
Conditional native readings are labelled on the plot. Provenance retains
the selected quality plane, source evidence and original frame warnings.
Spectral flux measures change along bands, while event curves use
elapsed time. Reference calibration requires verification through
hypervideoR. The selected plane of standard uncertainties is saved in
the uncertainty field of the plot provenance, independently of display
limits.

## Usage

``` r
hsa_display_spec(
  limits,
  palette = "viridis",
  unit = NULL,
  wavelength = NULL,
  reference = "explicit"
)

hsa_render_frame(frame, spec, slot_id = NULL, band = 1L, expected = NULL)

hsa_event_view(summary, spec, events = numeric(), max_gap = Inf)
```

## Arguments

- limits:

  Two increasing fixed rendering limits.

- palette:

  Palette accepted by
  [`hsa_palette()`](https://cttir.github.io/hyperspectaculR/reference/hsa_palette.md).

- unit:

  Optional required unit of the input block.

- wavelength:

  Optional required measured wavelength in nm.

- reference:

  Identifier of the reference used to set the limits.

- frame:

  Plain spectral block containing values and valid arrays in row,
  column, band, slot order, a spatial mask, band_valid matrix, frames
  and bands tables, geometry, quantity and provenance.

- spec:

  Output of hsa_display_spec().

- slot_id:

  Original positive slot, required when more than one exists.

- band:

  One-based position in the selected band table.

- expected:

  Optional named list of frame_id, interpretation or product to guard
  against stale playback responses.

- summary:

  Data frame in acquisition order with numeric time in seconds and
  value, logical valid and optional lower, upper and segment columns.
  State, skipped slots and explicit clock breaks also split runs. Use
  one sequence and clock. Tracked series require the matching
  hypervideoR validator and retain the original motion gap limit.

- events:

  Optional finite elapsed times of already estimated events.

- max_gap:

  Maximum elapsed seconds across which a line may be drawn.

## Value

A fixed display specification, a list containing a colour raster,
legend, quality states, source coordinates, plot and provenance, or a
ggplot of observed runs with explicit breaks.

## Examples

``` r
spec <- hsa_display_spec(c(0, 1), unit = "fraction")
hsa_event_view(data.frame(time = c(0, 1, 3), value = c(0, .5, 1),
                          valid = c(TRUE, FALSE, TRUE)), spec, max_gap = 1)
```
