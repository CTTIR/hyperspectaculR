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


native_fixture <- function(b) {
  b$provenance$policy <- "native"
  b$provenance$support <- list(scope = "native", calibrated = FALSE,
                               rule = "native-v1")
  b$frames$support_scope <- "native"
  b$quantity <- list(domain = "unknown", unit = "native", gain = NA_real_,
                     offset = NA_real_, applied = FALSE)
  f <- b$frames
  b$provenance$support_digest <- digest::digest(list(
    b$provenance$product, f$support_reason, f$frame_flags, f$slot, f$time,
    b$quality, b$valid, b$spatial, b$band_valid
  ), algo = "sha256", serializeVersion = 2L)
  b
}

test_that("conditional displays keep the measured flags and native codes", {
  b <- spectral_fixture()
  b$frames$frame_flags <- c(0L, 80L)
  b$frames$support_scope <- "native"
  b$frames$support_reason <- "conditional"
  b$provenance$policy <- "native"
  b$provenance$support <- list(scope = "native", calibrated = FALSE)
  expect_error(hsa_render_frame(b, hsa_display_spec(c(0, 1)), 46), "native")
  b$quality[1, 1, 2] <- 24L
  b$valid[1, 1, , 2] <- FALSE
  b$valid[2, 1, , 2] <- NA
  b <- native_fixture(b)
  changed <- b
  changed$valid[1, 1, 1, 2] <- TRUE
  expect_error(hsa_render_frame(changed, hsa_display_spec(c(0, 24)), 46), "native")
  s <- hsa_display_spec(c(0, 24), unit = "native")
  y <- hsa_render_frame(b, s, 46)
  expect_equal(y$provenance$usable, 4)
  expect_identical(y$provenance$quality, b$quality[, , 2])
  expect_identical(y$provenance$frame$frame_flags, 80L)
  expect_identical(y$legend$support_scope, "native")
  expect_match(y$plot$labels$title, "native")
  b$quality <- matrix(0L, 2, 3)
  expect_error(hsa_render_frame(b, s, 46), "quality")
})

test_that("a derived rendering keeps the original quality plane", {
  b <- spectral_fixture()
  b$stored_quality <- array(0L, dim(b$quality))
  b$stored_quality[1, 2, 2] <- 24L
  y <- hsa_render_frame(b, hsa_display_spec(c(0, 24)), 46)
  expect_identical(y$provenance$stored_quality, b$stored_quality[, , 2])
  expect_identical(y$state[1, 2], "invalid")
})

test_that("reference uncertainty follows verified samples only", {
  b <- spectral_fixture()
  u <- array(seq_along(b$values) / 100, dim(b$values))
  b$uncertainty <- u
  b$provenance$calibration <- list(id = "test")
  b$frames$calibration_id <- "test"
  b$frames$frame_flags <- NA_integer_
  local_mocked_bindings(
    .hsa_reference_validator = function() function(x) identical(x, b)
  )
  spec <- hsa_display_spec(c(0, 25))
  z <- hsa_render_frame(b, spec, 46, 2)
  expect_identical(z$provenance$uncertainty, u[,,2,2])
  expect_identical(hsa_provenance(z$plot)$uncertainty, u[,,2,2])
  expect_true(is.na(z$provenance$frame$frame_flags))
  a <- b
  a$uncertainty[1] <- 42
  expect_error(hsa_render_frame(a, spec, 46, 2), "calibration")
  a <- spectral_fixture()
  a$frames$calibration_id <- "partial"
  expect_error(hsa_render_frame(a, spec, 46, 2), "calibration")
  a <- spectral_fixture()
  a$provenance$calibration <- list()
  expect_error(hsa_render_frame(a, spec, 46, 2), "calibration")
  a <- spectral_fixture()
  a$uncertainty <- u
  expect_error(hsa_render_frame(a, spec, 46, 2), "calibration")
})

test_that("a frame verifies all observations before selecting a plane", {
  b <- spectral_fixture()
  b$provenance$observation_sha256 <- strrep("d", 64)
  spec <- hsa_display_spec(c(0, 25))
  local_mocked_bindings(
    .hsa_reader_validator = function(validator) {
      expect_identical(validator, "hv_validate_block")
      function(x) identical(x, b)
    }
  )
  expect_true(all(hsa_render_frame(b, spec, 46)$state == "valid"))
  a <- b
  a$values[1] <- 999
  expect_error(hsa_render_frame(a, spec, 46), "receipt")
  a <- b
  a$geometry$origin <- c(5, 3)
  expect_error(hsa_render_frame(a, spec, 46), "receipt")
})
