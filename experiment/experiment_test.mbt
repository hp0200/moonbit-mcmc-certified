///|
fn expect_experiment(
  result : Result[@experiment.ExperimentResult, @kernel.KernelError],
) -> @experiment.ExperimentResult raise {
  match result {
    Ok(value) => value
    Err(_) => fail("experiment must succeed")
  }
}

///|
test "2D Gaussian MH is reproducible and passes diagnostics" {
  let first = expect_experiment(
    @experiment.run_gaussian_mh(2026UL, 8, 2000, 300),
  )
  let second = expect_experiment(
    @experiment.run_gaussian_mh(2026UL, 8, 2000, 300),
  )
  assert_true(first.chains().bitwise_equal(second.chains()))
  assert_eq(first.chain_hash(), second.chain_hash())
  assert_eq(first.diagnostic_hash(), second.diagnostic_hash())
  assert_true(first.is_trusted())
  let report = first.report()
  assert_eq(report.n_params(), 2)
  assert_true(report.r_hat(0) >= 1.0 && report.r_hat(0) < 1.01)
  assert_true(report.r_hat(1) >= 1.0 && report.r_hat(1) < 1.01)
  assert_true(report.ess(0) > 400.0 && report.ess(1) > 400.0)
  assert_true(report.mcse(0) > 0.0 && report.mcse(1) > 0.0)
  let chains = first.chains()
  let mut sum_x = 0.0
  let mut sum_y = 0.0
  for c in 0..<chains.n_chains() {
    for t in 0..<chains.n_steps() {
      sum_x = sum_x + chains.get(c, t, 0)
      sum_y = sum_y + chains.get(c, t, 1)
    }
  }
  let count = chains.n_samples().to_double()
  assert_true(@detmath.det_abs(sum_x / count - 0.5) < 0.2)
  assert_true(@detmath.det_abs(sum_y / count + 1.0) < 0.2)
}

///|
test "2D Ising Gibbs is reproducible and physically consistent" {
  let first = expect_experiment(
    @experiment.run_ising_gibbs(4242UL, 8, 1600, 300, 6, 0.3),
  )
  let second = expect_experiment(
    @experiment.run_ising_gibbs(4242UL, 8, 1600, 300, 6, 0.3),
  )
  assert_true(first.chains().bitwise_equal(second.chains()))
  assert_eq(first.chain_hash(), second.chain_hash())
  assert_eq(first.diagnostic_hash(), second.diagnostic_hash())
  let report = first.report()
  assert_eq(report.n_params(), 2)
  assert_true(@detmath.det_is_finite(report.r_hat(0)))
  assert_true(@detmath.det_is_finite(report.r_hat(1)))
  assert_true(report.ess(0) > 0.0 && report.ess(1) > 0.0)
  assert_true(report.mcse(0) >= 0.0 && report.mcse(1) >= 0.0)
  let chains = first.chains()
  for c in 0..<chains.n_chains() {
    for t in 0..<chains.n_steps() {
      let magnetization = chains.get(c, t, 0)
      let energy = chains.get(c, t, 1)
      assert_true(magnetization >= -1.0 && magnetization <= 1.0)
      assert_true(energy >= -2.0 && energy <= 2.0)
    }
  }
}

///|
test "cross-backend golden hashes for both experiments" {
  let gaussian = expect_experiment(
    @experiment.run_gaussian_mh(2026UL, 8, 2000, 300),
  )
  let ising = expect_experiment(
    @experiment.run_ising_gibbs(4242UL, 8, 1600, 300, 6, 0.3),
  )
  assert_eq(gaussian.chain_hash(), 9033267802878035295UL)
  assert_eq(gaussian.diagnostic_hash(), 7566172569417617052UL)
  assert_eq(ising.chain_hash(), 212066465830092346UL)
  assert_eq(ising.diagnostic_hash(), 5110848853310869545UL)
}

///|
test "experiment chains round-trip through serialization" {
  let result = expect_experiment(
    @experiment.run_ising_gibbs(7UL, 2, 20, 5, 4, 0.25),
  )
  let bytes = result.chains().to_bytes()
  let restored = @chain.Chains::from_bytes(bytes).unwrap()
  assert_true(result.chains().bitwise_equal(restored))
  assert_eq(result.chain_hash(), restored.hash())
  let report_restored = @diag.diagnose(restored)
  assert_true(result.report().bitwise_equal(report_restored))
  assert_eq(result.diagnostic_hash(), report_restored.hash())
}

///|
test "invalid experiment configuration is rejected" {
  let bad_size = @experiment.run_ising_gibbs(1UL, 2, 10, 0, 1, 0.3)
  assert_true(bad_size is Err(@kernel.KernelErrorInvalidConfiguration))
  let bad_beta = @experiment.run_ising_gibbs(1UL, 2, 10, 0, 4, -0.1)
  assert_true(bad_beta is Err(@kernel.KernelErrorInvalidConfiguration))
}

///|
test "cross-backend golden hashes for asymmetric proposal MH" {
  let proposal = @kernel.AsymmetricRandomWalkProposal::new(2, 1.0, 1.3)
  let initial = FixedArray::from_array([0.0, 0.0])
  let chains = match
    @kernel.run_mh_asymmetric(
      proposal, @experiment.gaussian_2d_log_density, 2, initial, 8, 4000, 500, 2028UL,
      "gaussian-2d-asymmetric",
    ) {
    Ok(value) => value
    Err(_) => fail("asymmetric experiment must succeed")
  }
  let report = @diag.diagnose(chains)
  assert_true(report.is_trusted())
  assert_eq(report.overall_status().label(), "trusted")
  assert_eq(chains.hash(), 9291129376794550844UL)
  assert_eq(report.hash(), 6725679070547777551UL)
}
