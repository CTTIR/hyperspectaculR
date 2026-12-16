spectral_fixture <- function() {
  d <- c(2L,3L,2L,2L)
  list(values = array(seq_len(prod(d)), d), valid = array(TRUE,d),
       spatial = array(TRUE,d[c(1,2,4)]), band_valid = matrix(TRUE,2,2),
       quality = array(NA_integer_,d[c(1,2,4)]),
       frames = data.frame(frame_id = c("f1","f2"), slot = c(1L,46L),
         sequence_id = "s", acquisition_id = "a", time = c(0,2),
         capture_tick = c("5000","7000"), clock_id = "A", segment = 1L,
         timing_quality = "ordered"),
       bands = data.frame(native_index = c(18,41), wavelength = c(540,670)),
       geometry = list(origin = c(3,5), transform = diag(3)),
       quantity = list(domain = "reflectance", unit = "fraction", gain = 1,
                       offset = 0, applied = TRUE),
       provenance = list(source_sha256 = strrep("a",64), interpretation = "v1",
                        product = "stored"))
}
test_that("a locked display survives changes to the surrounding histogram", {
  b <- spectral_fixture()
  b$values[1,1,1,2] <- 1
  b$spatial[2,1,1] <- NA
  b$valid[1,2,1,1] <- FALSE
  s <- hsa_display_spec(c(0,10), unit = "fraction", wavelength = 540)
  x <- hsa_render_frame(b,s,1)
  y <- hsa_render_frame(b,s,46)
  expect_identical(x$raster[1,1],y$raster[1,1])
  expect_identical(x$state[2,1],"unknown")
  expect_identical(x$state[1,2],"invalid")
  expect_equal(hsa_provenance(x$plot)$usable,4)
  expect_error(hsa_render_frame(b,s,2),"original slot")
  expect_error(hsa_render_frame(b,s,1,2),"wavelength")
  expect_error(hsa_render_frame(b,s,1,expected=list(frame_id="other")),"Stale")
  s$limits <- c(0,1)
  expect_error(hsa_render_frame(b,s,1),"changed")
})

test_that("time gaps and invalid samples break trajectories", {
  s <- hsa_display_spec(c(0,1))
  d <- data.frame(time=c(0,.1,.4,.6,1.9,2), value=seq(0,1,.2),
                  valid=c(TRUE,TRUE,FALSE,TRUE,TRUE,TRUE))
  p <- hsa_event_view(d,s,max_gap=.5)
  expect_identical(p$data$run,c(1L,1L,3L,4L,4L))
  expect_equal(hsa_provenance(p)$excluded,3)
  expect_no_error(ggplot2::ggplot_build(p))
  expect_false(inherits(p$theme$axis.text, "element_blank"))
  expect_false(inherits(p$theme$axis.title, "element_blank"))
})
