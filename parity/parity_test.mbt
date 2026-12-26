///|
test "reference parity fixture passes" {
  let fixture_text = reference_fixture_text()
  let report = @parity.evaluate_fixture(fixture_text)
  if !report.is_passed() {
    println(report.summary())
  }
  assert_eq(report.status().label(), "passed")
  assert_true(report.exact_total() > 0)
  assert_true(report.tolerance_total() > 0)
  assert_eq(report.exact_passed(), report.exact_total())
  assert_eq(report.tolerance_passed(), report.tolerance_total())
  assert_eq(report.failures().length(), 0)
  assert_true(fixture_text.contains("\"reference_scipy\""))
  assert_true(fixture_text.contains("\"reference_arviz\""))
  assert_true(report.tolerance_total() > 52)
}

///|
test "missing reference fixture is skipped explicitly" {
  let report = @parity.parity_missing_fixture(
    "tools/does_not_exist_fixture.json",
  )
  assert_eq(report.status().label(), "skipped")
  assert_true(report.skipped_reason() is Some(_))
  let summary = report.summary()
  assert_true(summary.has_prefix("status=skipped\n"))
  assert_true(summary.contains("dependency_missing"))
}

///|
test "malformed or unsupported fixtures are rejected" {
  let malformed = @parity.evaluate_fixture("{ not json")
  assert_eq(malformed.status().label(), "invalid")
  assert_true(malformed.failures().length() > 0)
  let unsupported = @parity.evaluate_fixture("{\"format_version\": 2}")
  assert_eq(unsupported.status().label(), "invalid")
  let failures = unsupported.failures()
  assert_true(failures[0].contains("unsupported_fixture_version"))
}
