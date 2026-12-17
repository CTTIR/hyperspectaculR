test_that("event curves break across absent slots and declared boundaries", {
  d <- data.frame(
    time = 0:7, value = 0:7, valid = TRUE, slot = c(1, 2, 4:9),
    sequence_id = "movie", clock_id = "camera",
    state = c(rep("present", 4), "missing", rep("present", 3)),
    break_before = c(TRUE, rep(FALSE, 5), TRUE, FALSE)
  )
  s <- hsa_display_spec(c(0, 7))
  p <- hsa_event_view(d, s, max_gap = 2)
  expect_equal(p$data$run, c(1, 1, 2, 2, 4, 5, 5))
  expect_equal(hsa_provenance(p)$excluded, 5L)
  expect_no_error(ggplot2::ggplot_build(p))
  d$clock_id[1] <- "other"
  expect_error(hsa_event_view(d, s), "clock")
})

test_that("checked response panels retain units, geometry and support", {
  pkg <- "hypervideoR"
  skip_if_not_installed(pkg)
  skip_if_not("hv_response_map" %in% getNamespaceExports(pkg))
  h <- hypervideoR::hv_open(hypervideoR::hv_example())
  on.exit(hypervideoR::hv_close(h))
  b <- hypervideoR::hv_read_block(h, bands = c(1, 7))
  m <- hypervideoR::hv_response_map(b, 2, b$frames$time[c(1, 3)], .25)
  s <- hsa_display_spec(c(-250, 250), unit = "native", wavelength = 600)
  panel <- hsa_response_view(m, s)
  expect_no_error(ggplot2::ggplot_build(panel))
  receipt <- hsa_provenance(panel)
  expect_equal(receipt$usable, sum(m$valid))
  expect_identical(receipt$geometry, m$geometry)
  expect_identical(receipt$digest, m$digest)
  expect_equal(panel$data$value, as.vector(m$mean))
  expect_error(hsa_response_view(m, s, "area"), "unit")
  expect_error(hsa_response_view(m, s, expected = "other"), "unexpected")
  expect_error(hsa_response_view(m, hsa_display_spec(c(0, 1), wavelength = 500)),
               "wavelength")
  m$area[1, 1] <- 9
  expect_error(hsa_response_view(m, s), "Changed")
  z <- hypervideoR::hv_track(b, 25:39, 25:39, 1, radius = 3)
  w <- matrix(0, 64, 96)
  w[28:36, 28:36] <- 1
  d <- hypervideoR::hv_track_series(b, z, w, 2, .25)
  p <- hsa_event_view(d, s)
  expect_match(p$labels$subtitle, "proposal")
  expect_equal(hsa_provenance(p)$max_gap, .25)
  expect_error(hsa_event_view(d, hsa_display_spec(c(0, 1), unit = "s")), "unit")
  d$value[2] <- 14
  expect_error(hsa_event_view(d, s), "intact")
})
