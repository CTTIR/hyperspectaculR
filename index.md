# hyperspectaculR ![hyperspectaculR logo](reference/figures/logo-with-name.png)

Zenodo DOI reserved for the release: `10.5281/zenodo.21889974` (not yet
published).

[![R-CMD-check](https://github.com/CTTIR/hyperspectaculR/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/CTTIR/hyperspectaculR/actions/workflows/R-CMD-check.yaml)
[![pkgdown](https://github.com/CTTIR/hyperspectaculR/actions/workflows/pkgdown.yaml/badge.svg)](https://cttir.github.io/hyperspectaculR/)

[CTTIR](https://cttir.github.io/website/) · [Hyperspectral
imaging](https://cttir.github.io/website/projects/hsi-tissue-characterization/)
· [hyperloom](https://github.com/CTTIR/hyperloom)

Artistic compositions and descriptive summaries of hyperspectral
imagery. Version **0.3.0** consumes an `hsi_cube` or numeric
`(rows, cols, bands)` array and returns composable ggplots. It does not
read recordings, calibrate values or infer physiology. Readers such as
[hyperspectR](https://github.com/CTTIR/hyperspectR) provide upstream
integration.

Compositions use the spectral dimension to reveal spatial and spectral
structure. Supported edge cases include single-band density, repeated
mandala selections, overlapping fusion groups and singleton quartiles;
these can reduce to a single-band result. Every figure records what was
calculated and how it was displayed.

## Quickstart

Make a synthetic cube and check which measured band each ring
represents.

``` r

library(hyperspectaculR)
cube <- hsa_demo_cube(rows = 24, cols = 32, bands = 12, seed = 42)
rings <- hsa_mandala(cube, n_rings = 8, sampling = "wavelength")
print(rings)
hsa_provenance(rings)$selection$ring_band_indices
```

## Guides

[Read the illustrated
guide](https://cttir.github.io/hyperspectaculR/articles/hyperspectaculR.html)
for a moving target, a fixed colour scale and a per-band support audit.

| Guide | What you will learn |
|:---|:---|
| [Spectral compositions](https://github.com/CTTIR/hyperspectaculR/blob/main/vignettes/hyperspectaculR.Rmd) | Trace band choices, masks and display limits from source values to a plot. |
| [Recorded replay](https://github.com/CTTIR/hypervideoR/blob/main/vignettes/recorded-replay.Rmd) | Read original slots and retain elapsed times and gaps before comparing frames. |

## Install and reproduce

Requires R \>= 4.1.0, ggplot2 \>= 3.4.0, viridisLite \>= 0.4.0 and the
dependencies in `DESCRIPTION`. From a local checkout, install required
dependencies and the package with:

``` sh
Rscript -e 'install.packages("remotes", repos = "https://cloud.r-project.org")'
Rscript -e 'remotes::install_local(".", dependencies = NA, upgrade = "never", build_vignettes = FALSE)'
Rscript data-raw/make-showcase.R
```

This installs required packages without updating unrelated installed
packages. If an installed dependency is below its declared minimum,
update that dependency explicitly and retry. Building the optional
vignette also requires `knitr`, `rmarkdown` and Pandoc; set
`build_vignettes = TRUE` when those are available. The default gallery
command uses synthetic data. Leave the optional recording path variables
unset when reproducing it.

For optional patchwork composition with ggplot2 3.4.0, the tested
compatible version is patchwork 1.1.3; current patchwork requires a
newer ggplot2 in practice. The minimum-compatibility workflow checks
both selected old and current dependency combinations.

``` r

library(hyperspectaculR)
cube <- hsa_demo_cube(seed = 42)  # 48 x 64 x 24; physical coordinates in nm
hsa_mandala(cube, n_rings = 12)
hsa_spectral_flux(cube)
hsa_fusion(cube)
hsa_spectral_density(cube, nbins = 64, show_limits = TRUE)
```

The default script needs no recordings or reader packages. Seed,
parameters, version and compact provenance are in
`man/figures/gallery-provenance.R`. An explicit `HSA_SHOWCASE_LAB_RDS`
or `HSA_SHOWCASE_CUBERT_PATH` may enable local laboratory integration
under `showcase/laboratory`; failure still leaves the synthetic gallery
and studies available. Calibration must come from known metadata or a
documented calibration workflow, never from numeric range alone.

## Validity, coordinates and display

``` r

cube$mask <- matrix(TRUE, 48, 64)
cube$mask[1:4, ] <- FALSE
cube$data[10, 10, 2] <- Inf
p <- hsa_fusion(cube, red = 17:24, green = 9:16, blue = 1:8)
q <- hsa_fusion(cube, red = 17:24, green = 9:16, blue = 1:8,
                missing = "available")
hsa_provenance(q)$missingness  # inspect per-channel contributor summaries

# Extracting $data alone drops cube-level mask/wavelength fields.
# A plain array has band-index coordinates unless attributes provide metadata.
hsa_spectral_density(cube$data)
hsa_mandala(cube, n_rings = 12, sampling = "wavelength")
hsa_fusion(cube, red = c(590, 605), green = c(555, 570),
           blue = c(505, 520), by = "wavelength")
```

Masks exclude spatial pixels; `NA`, `NaN` and infinities exclude
observations. Image quantities require their selected bands to be
finite. Fusion defaults to `missing = "propagate"`; `"available"`
averages each channel’s finite contributors and still requires a
contribution in all three channels. Default fusion uses disjoint
contiguous index thirds, highest indices to red, regardless of `by`.
Explicit wavelength targets select the nearest measured band, ties
towards the shorter wavelength. Index requests are whole indices;
physical requests require a strictly increasing numeric wavelength
vector in nm. Cube fields use exact names (`data`, `mask`,
`wavelengths`); similarly named metadata does not supply or override
these fields. A declared unknown wavelength axis uses band indices.
Per-sample support from hyperspectR and hypermodR is honoured alongside
the spatial mask. Density provenance separates `excluded_support` from
nonfinite observations. Strict Cubert views require clear frame flags
and measured quality.

Available-case provenance retains each channel’s selected-band count,
minimum/maximum contributors, complete-pixel count and
no-contributor-pixel count. It does not retain a contributor count for
every spatial pixel.

Range and type-7 percentile stretches map raw values to `[0, 1]`.
Collapsed percentile limits fall back to the finite range; constant data
map to the dark endpoint. `stretch = "none"` preserves raw values and
checks them against the fixed `display_limits` domain. Its endpoints
must contain every finite rendered value. Scalar plot data retain
`raw_value`; fusion retains `raw_r`, `raw_g`, `raw_b`. Value labels
default to **input value**.

``` r

p <- hsa_mandala(cube, n_rings = 12, stretch = "none",
                 display_limits = c(-1, 1), value_label = "input value")
hsa_provenance(p)$enhancement  # endpoints, exclusions, method and fallback
p + ggplot2::theme(plot.title = ggplot2::element_text(size = 16)) +
  ggplot2::labs(title = "My scene")
```

`+ theme()` and `+ labs()` preserve original-rendering provenance.
Arbitrary later edits are not recalculated. Inspect each component
before assembling a patchwork;
[`hsa_provenance()`](https://cttir.github.io/hyperspectaculR/reference/hsa_provenance.md)
rejects the combined object.

## Synthetic gallery

![Radial synthetic scene using twelve measured bands and disclosed
band-index sampling](reference/figures/gallery-mandala.png)

Radial synthetic scene using twelve measured bands and disclosed
band-index sampling

Mandala rings are spatial areas, not estimates of a spectral
distribution. Physical targets may repeat measured bands; full ring
selections and empty rings remain in provenance when captions abbreviate
long selections.

![Synthetic cumulative mean absolute change with its enhancement
endpoints](reference/figures/gallery-flux.png)

Synthetic cumulative mean absolute change with its enhancement endpoints

For adjacent measured values, total change is `V = sum(abs(diff(x)))`;
default mean step is `V/(B-1)`. Both have input-value units (the latter
per measured step). `normalization = "wavelength_span"` gives `V/L` in
input value per nm, the mean absolute slope of a piecewise-linear
spectrum across span `L`. For a noiseless rise from 0 to 1 across 400
nm, three and six bands give mean steps 0.5 and 0.2, but both give a
physical slope of 0.0025 per nm. This does not establish universal
sampling comparability: gaps miss unresolved peaks, and interpolation
cannot recover them.

![Three-channel synthetic fusion showing compact actual group ranges and
per-channel stretches](reference/figures/gallery-fusion.png)

Three-channel synthetic fusion showing compact actual group ranges and
per-channel stretches

![Exact synthetic spectral density with retained pixel envelope and
global percentile references](reference/figures/gallery-density.png)

Exact synthetic spectral density with retained pixel envelope and global
percentile references

Density bins include both outer limits and are right closed internally.
Values outside the range are dropped, not clipped. Per band,
`eligible = finite + nonfinite` and `finite = below + kept + above`;
masked pixels are excluded from eligible counts. `normalise = "band"`
divides by **retained** counts; empty bands have missing shares and gaps
in overlays. White binned means and 5–95% pixel envelopes describe
retained populations, not confidence intervals. Gold references use raw
finite eligible observations, including those outside the displayed
range; they are separate from image enhancement endpoints. Histogram
rectangles use midpoint boundaries on irregular spectral grids; one band
uses a disclosed coordinate width of one. Raw counts, breaks, references
and accounting are available through
[`hsa_provenance()`](https://cttir.github.io/hyperspectaculR/reference/hsa_provenance.md).

## Recorded change and coverage

With a current [hypervideoR](https://github.com/CTTIR/hypervideoR), show
the mean change after an initial baseline on a fixed grid. Use the same
display limits for each comparable recording. The example uses a
synthetic moving target with a pulse in its 600 nm band.

``` r

h <- hypervideoR::hv_open(hypervideoR::hv_example())
b <- tryCatch(hypervideoR::hv_read_block(h, bands = 7),
              finally = hypervideoR::hv_close(h))
m <- hypervideoR::hv_response_map(b, 1, b$frames$time[c(1, 3)], .25)
spec <- hsa_display_spec(c(-250, 250), unit = "native", wavelength = 600)
signal <- hsa_response_view(m, spec, expected = b$provenance$product)
signal
hsa_response_view(m, hsa_display_spec(c(0, 1), unit = "fraction"), "coverage")
```

![Mean change at fixed coordinates with insufficient support in
magenta.](reference/figures/response-view.png)

Mean change at fixed coordinates with insufficient support in magenta.

Check the coverage panel for unsupported locations. Movement alone can
produce spatial changes.
[`hsa_event_view()`](https://cttir.github.io/hyperspectaculR/reference/hsa_display_spec.md)
labels proposed tracks and breaks lines at skipped slots, missing
observations and clock boundaries.

## Experimental descriptive summaries

![Nonnegative RMS spectral slope of the synthetic cube with units and
noise sensitivity stated](reference/figures/gallery-gradient.png)

Nonnegative RMS spectral slope of the synthetic cube with units and
noise sensitivity stated

[`hsa_spectral_gradient()`](https://cttir.github.io/hyperspectaculR/reference/hsa_spectral_gradient.md)
computes `G = sqrt(sum(h * (diff(x)/h)^2)/L)` for wavelength intervals
`h` and span `L`. It is nonnegative, in input value per nm, and requires
physical coordinates. It is neither a signed derivative nor a spatial
gradient. At wavelengths `(500, 501, 505)` with values `(0, 2, 2)`, mean
absolute slope is 0.4 per nm and RMS slope is approximately 0.894427 per
nm. Short intervals and noise can dominate. For independent noise of SD
`sigma` on a flat signal, `E[G^2] = 2 * sigma^2 / L * sum(1/h)`; adding
noisy bands can increase G.

![Three within-pixel spectral quartile panels with a shared enhancement
domain and visible legend](reference/figures/gallery-quartiles.png)

Three within-pixel spectral quartile panels with a shared enhancement
domain and visible legend

[`hsa_spectral_quartiles()`](https://cttir.github.io/hyperspectaculR/reference/hsa_spectral_quartiles.md)
gives type-7 25th, 50th and 75th percentiles, weighting **measured bands
equally**. The values `(0, 1, 4, 9)` give `(0.75, 2.5, 5.25)`;
reordering them preserves quartiles but can change flux. One pooled
stretch and one legend apply to all three panels. These quantities
discard spectral order, depend on sampling density and are not
uncertainty intervals. Both new summaries are experimental, descriptive
and require complete finite spectra. No physiological interpretation
follows from them. See the [sampling evidence (source
Markdown)](https://github.com/CTTIR/hyperspectaculR/blob/main/planning/evidence/sampling.md)
for independent examples, assumptions and reproducible experiments.

## Migrating to 0.2.0

Visible results can change: invalid image pixels are transparent; zero
flux and constant images use the dark endpoint; default fusion thirds
cover every band exactly once; raw display domains stay fixed; density
coordinates, retained populations and reference lines are now explicit.
Missing wavelengths are labelled as band indices, not nm. Experimental
slope/quartile renderers and
[`hsa_provenance()`](https://cttir.github.io/hyperspectaculR/reference/hsa_provenance.md)
are new exports.

Malformed masks or wavelengths, fractional/out-of-range indices,
duplicate selections within a fusion group, incomplete explicit RGB
groups, invalid counts/probabilities, conflicting flux normalisation
controls, and raw values outside `display_limits` now raise errors.
Entirely invalid renderings fail clearly. Existing argument order and
`normalise` flux behaviour are retained; use the appended
`normalization` selector for explicit physical units.

## Documentation, support and licence

The [rendered
guide](https://cttir.github.io/hyperspectaculR/articles/hyperspectaculR.html)
explains the supported compositions and their interpretation; its
[vignette
source](https://github.com/CTTIR/hyperspectaculR/blob/main/vignettes/hyperspectaculR.Rmd)
is also available. Use
[`help(package = "hyperspectaculR")`](https://cttir.github.io/hyperspectaculR/reference)
for function contracts and `citation("hyperspectaculR")` for citation
details. The candidate has no confirmed published DOI. Cite its package
version and repository. Publication metadata is tracked in the
repository file `planning/evidence/maintenance-2026-11-02.md`. Report
reproducible issues at
<https://github.com/CTTIR/hyperspectaculR/issues>.

MIT licensed; see the [full licence
text](https://github.com/CTTIR/hyperspectaculR/blob/main/LICENSE.md).

## Use of LLM tools

Where applicable, LLM tools were used for narrowly defined,
non-authorial tasks: copyediting, prose refinement, Markdown/LaTeX
formatting, boilerplate scaffolding (such as CI configurations and build
scripts), and code refactoring. Tools included [Chat
AI](https://kisski.gwdg.de/leistungen/2-02-llm-service/), the KISSKI
(GWDG) service, and self-hosted **Mistral Small (24B, Apache-2.0)**
served through a local **vLLM architecture** on an Ubuntu Linux
workstation with Intel processors and NVIDIA GPUs. Self-hosted use also
includes models that were further trained (fine-tuned) or weight-edited
in-house for specific tasks. All self-hosted models ran locally, with no
data sent to third parties.

All scientific claims, methodological choices, analyses, interpretations
and conclusions remain the authors’ own. Where applicable, LLM-generated
material must be reviewed and revised before inclusion, and references
must be verified against their DOI, arXiv ID or ISBN.

Local software setup: vLLM with Python/PyTorch, plus R and RStudio.

## Branding

Editable R sources and regeneration instructions are in
[tools/branding](https://github.com/CTTIR/hyperspectaculR/tree/main/tools/branding).
