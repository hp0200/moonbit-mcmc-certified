///|
fn gaussian_log_density(state : FixedArray[Double]) -> Double {
  let mut sum_sq = 0.0
  for i in 0..<state.length() {
    sum_sq = sum_sq + state[i] * state[i]
  }
  -0.5 * sum_sq
}

///|
test "metropolis-hastings is reproducible and mixes on a 2D Gaussian" {
  let proposal = @kernel.RandomWalkProposal::new(2, 1.0)
  let initial = FixedArray::from_array([0.0, 0.0])
  let first = @kernel.run_mh(
    proposal, gaussian_log_density, 2, initial, 4, 300, 100, 2026UL, "gaussian-2d",
  )
  let second = @kernel.run_mh(
    proposal, gaussian_log_density, 2, initial, 4, 300, 100, 2026UL, "gaussian-2d",
  )
  let chains_a = match first {
    Ok(value) => value
    Err(_) => fail("MH run must succeed")
  }
  let chains_b = match second {
    Ok(value) => value
    Err(_) => fail("MH run must succeed")
  }
  assert_eq(chains_a.n_chains(), 4)
  assert_eq(chains_a.n_steps(), 300)
  assert_eq(chains_a.n_params(), 2)
  assert_true(chains_a.bitwise_equal(chains_b))
  assert_eq(chains_a.hash(), chains_b.hash())
  let mut sum_x = 0.0
  let mut sum_y = 0.0
  let mut sum_x2 = 0.0
  let count = chains_a.n_chains() * chains_a.n_steps()
  for c in 0..<chains_a.n_chains() {
    for t in 0..<chains_a.n_steps() {
      let x = chains_a.get(c, t, 0)
      let y = chains_a.get(c, t, 1)
      sum_x = sum_x + x
      sum_y = sum_y + y
      sum_x2 = sum_x2 + x * x
    }
  }
  let mean_x = sum_x / count.to_double()
  let mean_y = sum_y / count.to_double()
  let var_x = sum_x2 / count.to_double() - mean_x * mean_x
  assert_true(@detmath.det_abs(mean_x) < 0.25)
  assert_true(@detmath.det_abs(mean_y) < 0.25)
  assert_true(var_x > 0.6 && var_x < 1.4)
}

///|
struct DeterministicProposal {
  step : Double
}

///|
impl @kernel.ProposalStrategy for DeterministicProposal with fn propose(
  self,
  current,
  _rng,
) {
  let next = FixedArray::make(current.length(), 0.0)
  for i in 0..<current.length() {
    next[i] = current[i] + self.step
  }
  next
}

///|
test "proposal strategy abstraction and invalid configuration" {
  let proposal = DeterministicProposal::{ step: 0.5, }
  let initial = FixedArray::from_array([0.0])
  let result = @kernel.run_mh(
    proposal,
    fn(_state : FixedArray[Double]) -> Double { 0.0 },
    1,
    initial,
    1,
    2,
    0,
    1UL,
    "strategy-test",
  )
  let chains = match result {
    Ok(value) => value
    Err(_) => fail("custom proposal strategy must run")
  }
  assert_eq(chains.get(0, 0, 0), 0.5)
  assert_eq(chains.get(0, 1, 0), 1.0)
  let invalid = @kernel.run_mh(
    proposal,
    fn(_state : FixedArray[Double]) -> Double { 0.0 },
    2,
    initial,
    1,
    2,
    0,
    1UL,
    "invalid",
  )
  assert_true(invalid is Err(@kernel.KernelErrorInvalidConfiguration))
  let bad_target = @kernel.run_mh(
    proposal,
    fn(_state : FixedArray[Double]) -> Double { @detmath.det_exp(1000.0) },
    1,
    initial,
    1,
    2,
    0,
    1UL,
    "bad-target",
  )
  assert_true(bad_target is Err(@kernel.KernelErrorNonFiniteTarget))
}

///|
struct UniformGibbs {
  dim : Int32
}

///|
impl @kernel.GibbsSampler for UniformGibbs with fn sweep(self, state, rng) {
  for i in 0..<self.dim {
    state[i] = rng.uniform_open01()
  }
}

///|
test "gibbs interface, observation mapping, and reproducibility" {
  let sampler = UniformGibbs::{ dim: 3, }
  let initial = FixedArray::from_array([0.5, 0.5, 0.5])
  let observer = fn(state : FixedArray[Double]) -> FixedArray[Double] {
    FixedArray::from_array([state[0] + state[1] + state[2]])
  }
  let first = @kernel.run_gibbs_observed(
    sampler, 3, initial, 2, 12, 3, 99UL, "uniform-gibbs", observer,
  )
  let second = @kernel.run_gibbs_observed(
    sampler, 3, initial, 2, 12, 3, 99UL, "uniform-gibbs", observer,
  )
  let chains_a = match first {
    Ok(value) => value
    Err(_) => fail("Gibbs run must succeed")
  }
  let chains_b = match second {
    Ok(value) => value
    Err(_) => fail("Gibbs run must succeed")
  }
  assert_eq(chains_a.n_params(), 1)
  assert_true(chains_a.bitwise_equal(chains_b))
  assert_eq(chains_a.hash(), chains_b.hash())
  for step in 0..<chains_a.n_steps() {
    let sum = chains_a.get(0, step, 0)
    assert_true(sum >= 0.0 && sum <= 3.0)
  }
  let full = @kernel.run_gibbs(
    sampler, 3, initial, 1, 4, 0, 7UL, "uniform-full",
  )
  let full_chains = match full {
    Ok(value) => value
    Err(_) => fail("full-state Gibbs run must succeed")
  }
  assert_eq(full_chains.n_params(), 3)
}
