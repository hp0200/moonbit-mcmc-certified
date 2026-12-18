///|
fn make_iid_chains() -> @chain.Chains {
  let meta = @chain.ChainMetadata::new(11UL, "iid", "sampler")
  let chains = @chain.Chains::zeros(4, 250, 1, meta).unwrap()
  let rng = @rng.Rng::from_seed(11UL)
  for c in 0..<4 {
    for t in 0..<250 {
      chains.set(c, t, 0, rng.uniform_open01())
    }
  }
  chains
}

///|
test "iid chains are trusted with high ESS" {
  let report = @diag.diagnose(make_iid_chains())
  assert_eq(report.n_chains(), 4)
  assert_eq(report.n_steps(), 250)
  assert_eq(report.n_params(), 1)
  assert_eq(report.overall_status().label(), "trusted")
  assert_true(report.is_trusted())
  assert_true(report.r_hat(0) >= 1.0 && report.r_hat(0) < 1.01)
  assert_true(report.ess(0) > 400.0)
  assert_true(report.mcse(0) > 0.0)
  assert_eq(report.r_hat_threshold(), 1.01)
  assert_eq(report.ess_threshold(), 400.0)
  assert_eq(report.status(0).label(), "trusted")
}

///|
test "between-chain shift triggers high R-hat" {
  let meta = @chain.ChainMetadata::new(1UL, "shifted", "sampler")
  let chains = @chain.Chains::zeros(2, 50, 1, meta).unwrap()
  let rng = @rng.Rng::from_seed(5UL)
  for c in 0..<2 {
    let offset = if c == 0 { 0.0 } else { 10.0 }
    for t in 0..<50 {
      chains.set(c, t, 0, offset + rng.uniform_open01())
    }
  }
  let report = @diag.diagnose(chains)
  assert_eq(report.overall_status().label(), "high_rhat")
  assert_true(report.r_hat(0) > 1.01)
  assert_true(!report.is_trusted())
}

///|
test "constant chains are marked degenerate" {
  let meta = @chain.ChainMetadata::new(1UL, "constant", "sampler")
  let chains = @chain.Chains::zeros(2, 20, 1, meta).unwrap()
  for c in 0..<2 {
    for t in 0..<20 {
      chains.set(c, t, 0, 3.0)
    }
  }
  let report = @diag.diagnose(chains)
  assert_eq(report.overall_status().label(), "degenerate_variance")
  assert_true(@detmath.det_is_nan(report.r_hat(0)))
  assert_true(@detmath.det_is_nan(report.ess(0)))
}

///|
test "slowly drifting chains are flagged for low ESS" {
  let meta = @chain.ChainMetadata::new(1UL, "drift", "sampler")
  let chains = @chain.Chains::zeros(4, 400, 1, meta).unwrap()
  for c in 0..<4 {
    let offset = c.to_double() * 0.001
    for t in 0..<400 {
      let u = t.to_double() / 399.0
      let wave = if u < 0.5 { 2.0 * u } else { 2.0 - 2.0 * u }
      chains.set(c, t, 0, wave + offset)
    }
  }
  let report = @diag.diagnose(chains)
  assert_eq(report.overall_status().label(), "low_ess")
  assert_true(report.r_hat(0) <= 1.01)
  assert_true(report.ess(0) < 400.0)
}

///|
test "insufficient or non-finite inputs are marked untrusted" {
  let meta = @chain.ChainMetadata::new(1UL, "short", "sampler")
  let one_chain = @chain.Chains::zeros(1, 10, 1, meta).unwrap()
  let short = @chain.Chains::zeros(2, 3, 1, meta).unwrap()
  assert_eq(
    @diag.diagnose(one_chain).overall_status().label(),
    "insufficient_samples",
  )
  assert_eq(
    @diag.diagnose(short).overall_status().label(),
    "insufficient_samples",
  )
  let bad = @chain.Chains::zeros(2, 10, 1, meta).unwrap()
  bad.set(0, 0, 0, 0.0)
  bad.set(0, 1, 0, 0x7FF8000000000000UL.reinterpret_as_double())
  let report = @diag.diagnose(bad)
  assert_eq(report.overall_status().label(), "non_finite")
}

///|
test "diagnostic reports support deterministic hashing and equality" {
  let first = @diag.diagnose(make_iid_chains())
  let second = @diag.diagnose(make_iid_chains())
  assert_true(first.bitwise_equal(second))
  assert_eq(first.hash(), second.hash())
  let modified_chains = make_iid_chains()
  modified_chains.set(0, 0, 0, 0.123)
  let modified = @diag.diagnose(modified_chains)
  assert_true(!first.bitwise_equal(modified))
  assert_true(first.hash() != modified.hash())
}
