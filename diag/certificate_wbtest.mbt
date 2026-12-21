///|
test "certificate classification boundary and conservative branches" {
  let rhat_ok = @detmath.Interval::new(1.0, 1.01)
  let ess_ok = @detmath.Interval::new(450.0, 500.0)
  let (status, reason) = classify_certificate_intervals(
    rhat_ok, ess_ok, false, 1.01, 400.0,
  )
  assert_eq(status.label(), "proven")
  assert_eq(reason.label(), "within_threshold")
  let (status, reason) = classify_certificate_intervals(
    rhat_ok, ess_ok, true, 1.01, 400.0,
  )
  assert_eq(status.label(), "proven")
  assert_eq(reason.label(), "within_threshold_conservative_ess")
  let (status, reason) = classify_certificate_intervals(
    @detmath.Interval::new(1.02, 1.03),
    ess_ok,
    false,
    1.01,
    400.0,
  )
  assert_eq(status.label(), "failed")
  assert_eq(reason.label(), "rhat_above_threshold")
  let (status, reason) = classify_certificate_intervals(
    @detmath.Interval::new(1.005, 1.015),
    ess_ok,
    false,
    1.01,
    400.0,
  )
  assert_eq(status.label(), "undecidable")
  assert_eq(reason.label(), "rhat_interval_crosses_threshold")
  let (status, reason) = classify_certificate_intervals(
    rhat_ok,
    @detmath.Interval::new(399.5, 400.5),
    false,
    1.01,
    400.0,
  )
  assert_eq(status.label(), "undecidable")
  assert_eq(reason.label(), "ess_interval_crosses_threshold")
  let (status, reason) = classify_certificate_intervals(
    rhat_ok,
    @detmath.Interval::new(399.5, 400.5),
    true,
    1.01,
    400.0,
  )
  assert_eq(status.label(), "undecidable")
  assert_eq(reason.label(), "ess_interval_crosses_threshold_conservative_ess")
  let (status, reason) = classify_certificate_intervals(
    rhat_ok,
    @detmath.Interval::new(100.0, 399.9),
    false,
    1.01,
    400.0,
  )
  assert_eq(status.label(), "failed")
  assert_eq(reason.label(), "ess_below_threshold")
  let (status, reason) = classify_certificate_intervals(
    rhat_ok,
    @detmath.Interval::new(100.0, 399.9),
    true,
    1.01,
    400.0,
  )
  assert_eq(status.label(), "failed")
  assert_eq(reason.label(), "ess_below_threshold_conservative_ess")
  let (status, reason) = classify_certificate_intervals(
    @detmath.Interval::new(1.01, 1.01),
    @detmath.Interval::new(400.0, 400.0),
    false,
    1.01,
    400.0,
  )
  assert_eq(status.label(), "proven")
  assert_eq(reason.label(), "within_threshold")
  let (status, reason) = classify_certificate_intervals(
    rhat_ok,
    @detmath.Interval::new(300.0, 400.0),
    false,
    1.01,
    400.0,
  )
  assert_eq(status.label(), "undecidable")
  assert_eq(reason.label(), "ess_interval_crosses_threshold")
}
