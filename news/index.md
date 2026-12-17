# Changelog

## hyperspectaculR 0.3.0

- Add checked temporal response and coverage panels for hypervideoR.
- Preserve clock boundaries, original slots and motion provenance in
  event plots. Reject mixed clocks and inconsistent display units.

### CRAN preparation

- Added an example to
  [`hsa_provenance()`](https://cttir.github.io/hyperspectaculR/reference/hsa_provenance.md);
  every exported function now has a runnable example.
- Reworded the Description (complete sentences, expanded RMS,
  ‘ggplot2’), added an `inst/WORDLIST` and `cran-comments.md`.
- Updated the maintainer e-mail address to <raban.heller@uni-ulm.de>.
- Includes all changes of the 0.2.0 and 0.2.0.9001 development
  candidates listed below.

### Bug fixes

- Subtitles and captions of the image renderers
  ([`hsa_mandala()`](https://cttir.github.io/hyperspectaculR/reference/hsa_mandala.md),
  [`hsa_spectral_flux()`](https://cttir.github.io/hyperspectaculR/reference/hsa_spectral_flux.md),
  [`hsa_fusion()`](https://cttir.github.io/hyperspectaculR/reference/hsa_fusion.md),
  [`hsa_spectral_gradient()`](https://cttir.github.io/hyperspectaculR/reference/hsa_spectral_gradient.md))
  are now wrapped to the width of the image panel, which depends on the
  column-to-row ratio of the cube. The former fixed line lengths ran
  past the panel on a default-size device, so the start of a caption was
  drawn outside the plot.
- Palette names are checked before any calculation, and an invalid
  `palette` now raises an error that names the argument and lists the
  available palettes. An abbreviated name such as `"mag"`, or `NULL`,
  was drawn correctly but recorded as given;
  [`hsa_provenance()`](https://cttir.github.io/hyperspectaculR/reference/hsa_provenance.md)
  now records the full name of the palette that was drawn.
- Validation errors raised inside helpers now name the function that was
  called and its arguments (`stretch`, `display_limits`) instead of
  internal functions and variables. An out-of-domain `stretch = "none"`
  request also reports the finite range of the values.
- [`hsa_spectral_density()`](https://cttir.github.io/hyperspectaculR/reference/hsa_spectral_density.md)
  draws its value-axis title vertically and keeps both axis titles clear
  of the tick labels;
  [`hsa_spectral_quartiles()`](https://cttir.github.io/hyperspectaculR/reference/hsa_spectral_quartiles.md)
  keeps the panel labels clear of the panels.

### Performance

- [`hsa_spectral_quartiles()`](https://cttir.github.io/hyperspectaculR/reference/hsa_spectral_quartiles.md)
  computes the quartiles of all pixels at once. Results are identical; a
  480 by 640 by 100 cube takes about 3 s instead of 23 s.

### Documentation

- The
  [`hsa_theme()`](https://cttir.github.io/hyperspectaculR/reference/hsa_theme.md)
  example shows a visible raster, and the help page explains how to
  match the device background to the theme outside
  [`ggplot2::ggsave()`](https://ggplot2.tidyverse.org/reference/ggsave.html).
  The vignette does so.
- Example figures on the reference pages of the site keep their colours
  in dark mode; the style rule that protects figures did not match them,
  so they were shown colour-inverted.
- The vignette introduction no longer names a superseded development
  version.
- The documentation is declared as British English (`Language: en-GB`);
  the help pages, README and vignette use British spelling throughout.
- `CITATION.cff` and `.zenodo.json` name the author as “R. Heller”, as
  in DESCRIPTION.

### Internal

- Removed an unused internal band-selection helper.

## hyperspectaculR 0.2.0.9001 (development candidate, not released)

- Copy and validate publication evidence in pkgdown’s actual output
  directory, including development sites under `docs/dev`. Exercise the
  hosted build’s default invocation and explicit output overrides before
  publishing the site.
- Match cube fields by exact name, require vector wavelength metadata
  and compare dimension sizes independently of their names. This
  prevents unrelated metadata from excluding pixels or bypassing
  coordinate-order validation.
- Correct arithmetic at subnormal scales while retaining ordinary-range
  definitions and rendering behavior.
- Document dependency installation and a readable two-panel composition;
  preserve full original provenance on each component.
- Update merged-candidate status and retain the unconfirmed prior DOI in
  the maintenance record instead of advertising it as an available
  citation.
- Require viridisLite \>= 0.4.0, the first version supplying all
  documented palettes. Older versions warned and substituted viridis
  while provenance still named the requested palette.
- Exclude local default graphics-device output from source packages.

## hyperspectaculR 0.2.0 (development candidate)

- Standardize the named v5 package logo across README, documentation
  pages and available application headers, with matching light and dark
  artwork.

- Validate real numeric cubes, optional spatial masks and strictly
  increasing physical wavelengths; keep absent wavelengths as band
  indices.

- Preserve invalid image pixels as transparent. Correct default fusion
  thirds and expose explicit available-contributor fusion with recorded
  counts.

- Fix raw display domains, zero/constant dark endpoints and collapsed
  percentile fallbacks. Retain raw values and complete enhancement
  records.

- Expose
  [`hsa_provenance()`](https://cttir.github.io/hyperspectaculR/reference/hsa_provenance.md)
  for compact original-rendering records, including selections,
  exclusions, endpoints and fallbacks; inspect patchwork components.

- Make density histograms exact with irregular-coordinate rectangles,
  retained population accounting, missing-band overlay gaps and global
  raw references.

- Add wavelength-span flux normalization and wavelength-target mandala
  sampling. Preserve legacy argument order and `normalise`; reject
  contradictory options.

- Add experimental nonnegative RMS spectral slope and equal-band type-7
  quartiles, with explicit units, shared quartile geometry and sampling
  limits.

- Bound large selection labels while retaining full provenance; avoid
  redundant band-buffer copies and use a conservative ordinary-range
  flux path with the full exponent-based calculation retained for
  extreme arithmetic.

- Replace recording-dependent public figures with a deterministic
  synthetic gallery, regenerate help and add
  rendering/minimum-compatibility checks.

- Require ggplot2 \>= 3.4.0; retain R \>= 4.1.0. Invalid metadata,
  counts, probabilities, indices, groups and out-of-domain raw values
  now error.

## hyperspectaculR 0.1.0

First release. Publication-grade artistic visualisation of hyperspectral
imagery, built on the `hsi_cube` class from `hyperspectR`.

### Compositions

Each requires the spectral axis: none could be produced from a single
wavelength, which is the rule the package holds itself to.

- [`hsa_spectral_density()`](https://cttir.github.io/hyperspectaculR/reference/hsa_spectral_density.md)
  draws the joint distribution of reflectance against wavelength across
  every pixel, with the mean spectrum and a 5–95% envelope read back off
  the same binned matrix. The only non-image composition, and the one
  the others should be read against — every image applies a contrast
  stretch, and this shows the distribution that stretch is applied to.
  `show_limits = TRUE` draws those limits onto it.
- [`hsa_mandala()`](https://cttir.github.io/hyperspectaculR/reference/hsa_mandala.md)
  renders concentric annuli, each drawn from a different wavelength,
  sweeping the spectrum outward from a chosen centre.
- [`hsa_spectral_flux()`](https://cttir.github.io/hyperspectaculR/reference/hsa_spectral_flux.md)
  sums the absolute change between consecutive bands, giving a field of
  spectral variability that responds to shape rather than spread —
  unlike a variance map, it is sensitive to band order.
- [`hsa_fusion()`](https://cttir.github.io/hyperspectaculR/reference/hsa_fusion.md)
  builds a colour composite from three averaged band groups, which
  suppresses per-band sensor noise relative to picking three
  wavelengths.

### Design decisions

- Every function returns a `ggplot`, so figures compose with
  `patchwork`, re-theme, and export reproducibly. Nothing writes a file
  as a side effect.
- Every rendering captions the contrast stretch and limits it applied.
  Stretching is what makes this data legible and also what makes it easy
  to mislead with, so it is never silent.
- [`hsa_palette()`](https://cttir.github.io/hyperspectaculR/reference/hsa_palette.md)
  offers only ramps monotonic in lightness, so ordering survives
  greyscale printing and stays legible to colourblind readers. Asking
  for `turbo` warns that it does not.
- Cubes are duck-typed rather than imported, so `hyperspectR` stays in
  Suggests — it is not on CRAN — while the art functions work anywhere a
  cube can be obtained.

### Not included, deliberately

Two visualisations from an earlier draft were dropped rather than
ported, both failing the package’s own rule. A 3-D height surface is one
scalar per pixel by definition, so its third dimension is a single band
or a derived index. A band animation is a sequence of single-band
images, so it fails frame by frame. Neither becomes defensible by being
rendered more attractively.

Dropping them also removes any need for `rayshader`, `rgl` or `gifski`.
