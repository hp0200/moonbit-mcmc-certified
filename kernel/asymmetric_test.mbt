///|
fn[P : @kernel.AsymmetricProposalStrategy] asym_log_q(
  proposal : P,
  from : FixedArray[Double],
  to : FixedArray[Double],
) -> Double {
  proposal.log_q(from, to)
}

///|
fn asym_test_inf() -> Double {
  0x7FF0000000000000UL.reinterpret_as_double()
}

///|
fn asym_test_nan() -> Double {
  0x7FF8000000000000UL.reinterpret_as_double()
}

///|
fn asym_test_neg_inf() -> Double {
  0xFFF0000000000000UL.reinterpret_as_double()
}

///|
struct FixedDeltaProposal {
  dim : Int32
  left : Double
  right : Double
  delta : Double
}

///|
impl @kernel.AsymmetricProposalStrategy for FixedDeltaProposal with fn propose(
  self,
  current,
  _rng,
) {
  let next = FixedArray::make(current.length(), 0.0)
  for i in 0..<current.length() {
    next[i] = current[i] + self.delta
  }
  next
}

///|
impl @kernel.AsymmetricProposalStrategy for FixedDeltaProposal with fn log_q(
  self,
  from,
  to,
) {
  if from.length() != self.dim || to.length() != self.dim {
    return asym_test_nan()
  }
  for i in 0..<self.dim {
    let delta = to[i] - from[i]
    if delta < -self.left || delta > self.right {
      return asym_test_neg_inf()
    }
  }
  -self.dim.to_double() * @detmath.det_log(self.left + self.right)
}

///|
impl @kernel.AsymmetricProposalStrategy for FixedDeltaProposal with fn validate(
  self,
) {
  self.dim > 0 &&
  self.left > 0.0 &&
  self.right > 0.0 &&
  @detmath.det_is_finite(self.left) &&
  @detmath.det_is_finite(self.right) &&
  @detmath.det_is_finite(self.delta)
}

///|
struct BadProposal {
  kind : Int32
  dim : Int32
}

///|
impl @kernel.AsymmetricProposalStrategy for BadProposal with fn propose(
  self,
  current,
  _rng,
) {
  if self.kind == 1 {
    return FixedArray::make(self.dim + 1, 0.0)
  }
  if self.kind == 2 {
    let next = FixedArray::make(self.dim, 0.0)
    next[0] = asym_test_nan()
    return next
  }
  let next = FixedArray::make(self.dim, 0.0)
  for i in 0..<self.dim {
    next[i] = current[i] + 0.5
  }
  next
}

///|
impl @kernel.AsymmetricProposalStrategy for BadProposal with fn log_q(
  self,
  from,
  _to,
) {
  if self.kind == 3 {
    return asym_test_nan()
  }
  if self.kind == 4 {
    return asym_test_inf()
  }
  -from.length().to_double()
}

///|
impl @kernel.AsymmetricProposalStrategy for BadProposal with fn validate(self) {
  self.kind != 5
}

///|
test "asymmetric proposal exposes analytic forward and reverse log densities" {
  let proposal = @kernel.AsymmetricRandomWalkProposal::new(1, 0.5, 2.0)
  assert_eq(proposal.dim(), 1)
  assert_eq(proposal.left_scale(), 0.5)
  assert_eq(proposal.right_scale(), 2.0)
  assert_true(proposal.is_valid())
  let from0 = FixedArray::from_array([0.0])
  let to07 = FixedArray::from_array([0.7])
  let forward = asym_log_q(proposal, from0, to07)
  assert_eq(forward, -@detmath.det_log(2.5))
  let reverse = asym_log_q(proposal, to07, from0)
  assert_true(@detmath.det_is_infinite(reverse) && reverse < 0.0)
  let boundary_left = asym_log_q(
    proposal,
    from0,
    FixedArray::from_array([-0.5]),
  )
  assert_true(@detmath.det_is_finite(boundary_left))
  let boundary_right = asym_log_q(
    proposal,
    from0,
    FixedArray::from_array([2.0]),
  )
  assert_true(@detmath.det_is_finite(boundary_right))
  let outside = asym_log_q(proposal, from0, FixedArray::from_array([-0.6]))
  assert_true(@detmath.det_is_infinite(outside) && outside < 0.0)
  let proposal_2d = @kernel.AsymmetricRandomWalkProposal::new(2, 1.0, 3.0)
  let from_2d = FixedArray::from_array([0.0, 1.0])
  let to_2d = FixedArray::from_array([0.5, 2.0])
  assert_eq(
    asym_log_q(proposal_2d, from_2d, to_2d),
    -2.0 * @detmath.det_log(4.0),
  )
  let signed_zero = asym_log_q(
    proposal,
    FixedArray::from_array([0.0]),
    FixedArray::from_array([-0.0]),
  )
  assert_true(@detmath.det_is_finite(signed_zero))
  let nonfinite = asym_log_q(
    proposal,
    FixedArray::from_array([asym_test_nan()]),
    from0,
  )
  assert_true(@detmath.det_is_nan(nonfinite))
  let invalid = @kernel.AsymmetricRandomWalkProposal::new(1, 0.0, 1.0)
  assert_true(!invalid.is_valid())
  assert_true(@detmath.det_is_nan(asym_log_q(invalid, from0, to07)))
  assert_true(
    !@kernel.AsymmetricRandomWalkProposal::new(1, -1.0, 1.0).is_valid(),
  )
  assert_true(
    !@kernel.AsymmetricRandomWalkProposal::new(1, 1.0, asym_test_inf()).is_valid(),
  )
  assert_true(
    !@kernel.AsymmetricRandomWalkProposal::new(1, 1.0, -1.0).is_valid(),
  )
  assert_true(
    @detmath.det_is_nan(
      asym_log_q(proposal, FixedArray::from_array([0.0, 1.0]), from0),
    ),
  )
}

///|
test "asymmetric MH is reproducible and mixes on a 2D Gaussian" {
  let proposal = @kernel.AsymmetricRandomWalkProposal::new(2, 0.6, 1.4)
  let initial = FixedArray::from_array([0.0, 0.0])
  let first = @kernel.run_mh_asymmetric(
    proposal, gaussian_log_density, 2, initial, 4, 300, 100, 2027UL, "asymmetric-gaussian-2d",
  )
  let second = @kernel.run_mh_asymmetric(
    proposal, gaussian_log_density, 2, initial, 4, 300, 100, 2027UL, "asymmetric-gaussian-2d",
  )
  let chains_a = match first {
    Ok(value) => value
    Err(_) => fail("asymmetric MH run must succeed")
  }
  let chains_b = match second {
    Ok(value) => value
    Err(_) => fail("asymmetric MH run must succeed")
  }
  assert_eq(chains_a.n_chains(), 4)
  assert_eq(chains_a.n_steps(), 300)
  assert_eq(chains_a.n_params(), 2)
  assert_eq(chains_a.metadata().kernel_name(), "asymmetric-metropolis-hastings")
  assert_true(chains_a.bitwise_equal(chains_b))
  assert_eq(chains_a.hash(), chains_b.hash())
  let mut sum_x = 0.0
  let mut sum_y = 0.0
  let count = chains_a.n_samples().to_double()
  for c in 0..<chains_a.n_chains() {
    for t in 0..<chains_a.n_steps() {
      sum_x = sum_x + chains_a.get(c, t, 0)
      sum_y = sum_y + chains_a.get(c, t, 1)
    }
  }
  let mean_x = sum_x / count
  let mean_y = sum_y / count
  assert_true(@detmath.det_abs(mean_x) < 0.35)
  assert_true(@detmath.det_abs(mean_y) < 0.35)
}

///|
test "asymmetric MH accepts and rejects using the proposal density ratio" {
  let reject_proposal = FixedDeltaProposal::{
    dim: 1,
    left: 0.5,
    right: 2.0,
    delta: 0.7,
  }
  let flat_target = fn(_state : FixedArray[Double]) -> Double { 0.0 }
  let rejected = @kernel.run_mh_asymmetric(
    reject_proposal,
    flat_target,
    1,
    FixedArray::from_array([0.2]),
    1,
    3,
    0,
    1UL,
    "flat-reject",
  )
  let reject_chains = match rejected {
    Ok(value) => value
    Err(_) => fail("asymmetric MH run must succeed")
  }
  for step in 0..<3 {
    assert_eq(reject_chains.get(0, step, 0), 0.2)
  }
  let accept_proposal = FixedDeltaProposal::{
    dim: 1,
    left: 0.5,
    right: 2.0,
    delta: 0.2,
  }
  let accepted = @kernel.run_mh_asymmetric(
    accept_proposal,
    flat_target,
    1,
    FixedArray::from_array([0.2]),
    1,
    3,
    0,
    1UL,
    "flat-accept",
  )
  let accept_chains = match accepted {
    Ok(value) => value
    Err(_) => fail("asymmetric MH run must succeed")
  }
  assert_true(@detmath.det_abs(accept_chains.get(0, 0, 0) - 0.4) < 1.0e-12)
  assert_true(@detmath.det_abs(accept_chains.get(0, 1, 0) - 0.6) < 1.0e-12)
  assert_true(@detmath.det_abs(accept_chains.get(0, 2, 0) - 0.8) < 1.0e-12)
}

///|
test "asymmetric MH accepts signed-zero boundary initial state" {
  let proposal = FixedDeltaProposal::{
    dim: 1,
    left: 1.0,
    right: 1.0,
    delta: 0.0,
  }
  let flat_target = fn(_state : FixedArray[Double]) -> Double { 0.0 }
  let result = @kernel.run_mh_asymmetric(
    proposal,
    flat_target,
    1,
    FixedArray::from_array([-0.0]),
    1,
    2,
    0,
    9UL,
    "signed-zero",
  )
  match result {
    Ok(chains) => {
      assert_true(@detmath.det_is_finite(chains.get(0, 0, 0)))
      assert_true(@detmath.det_is_finite(chains.get(0, 1, 0)))
    }
    Err(_) => fail("signed-zero initial state must be accepted")
  }
}

///|
test "asymmetric MH rejects invalid inputs and proposal densities" {
  let flat_target = fn(_state : FixedArray[Double]) -> Double { 0.0 }
  let initial = FixedArray::from_array([0.0])
  let good = @kernel.AsymmetricRandomWalkProposal::new(1, 1.0, 2.0)
  let bad_dim = @kernel.run_mh_asymmetric(
    BadProposal::{ kind: 1, dim: 1, },
    flat_target,
    1,
    initial,
    1,
    1,
    0,
    1UL,
    "bad-dim",
  )
  assert_true(bad_dim is Err(@kernel.KernelErrorDimensionMismatch))
  let bad_state = @kernel.run_mh_asymmetric(
    BadProposal::{ kind: 2, dim: 1, },
    flat_target,
    1,
    initial,
    1,
    1,
    0,
    1UL,
    "bad-state",
  )
  assert_true(bad_state is Err(@kernel.KernelErrorNonFiniteProposal))
  let bad_nan_q = @kernel.run_mh_asymmetric(
    BadProposal::{ kind: 3, dim: 1, },
    flat_target,
    1,
    initial,
    1,
    1,
    0,
    1UL,
    "bad-nan-q",
  )
  assert_true(bad_nan_q is Err(@kernel.KernelErrorInvalidProposalDensity))
  let bad_inf_q = @kernel.run_mh_asymmetric(
    BadProposal::{ kind: 4, dim: 1, },
    flat_target,
    1,
    initial,
    1,
    1,
    0,
    1UL,
    "bad-inf-q",
  )
  assert_true(bad_inf_q is Err(@kernel.KernelErrorInvalidProposalDensity))
  let bad_validate = @kernel.run_mh_asymmetric(
    BadProposal::{ kind: 5, dim: 1, },
    flat_target,
    1,
    initial,
    1,
    1,
    0,
    1UL,
    "bad-validate",
  )
  assert_true(bad_validate is Err(@kernel.KernelErrorInvalidConfiguration))
  let bad_target_nan = @kernel.run_mh_asymmetric(
    good,
    fn(_state : FixedArray[Double]) -> Double { asym_test_nan() },
    1,
    initial,
    1,
    1,
    0,
    1UL,
    "bad-target-nan",
  )
  assert_true(bad_target_nan is Err(@kernel.KernelErrorNonFiniteTarget))
  let bad_target_inf = @kernel.run_mh_asymmetric(
    good,
    fn(_state : FixedArray[Double]) -> Double { asym_test_inf() },
    1,
    initial,
    1,
    1,
    0,
    1UL,
    "bad-target-inf",
  )
  assert_true(bad_target_inf is Err(@kernel.KernelErrorNonFiniteTarget))
  let invalid_dim = @kernel.run_mh_asymmetric(
    good, flat_target, 0, initial, 1, 1, 0, 1UL, "bad-config",
  )
  assert_true(invalid_dim is Err(@kernel.KernelErrorInvalidConfiguration))
  let invalid_initial = @kernel.run_mh_asymmetric(
    good,
    flat_target,
    1,
    FixedArray::from_array([0.0, 1.0]),
    1,
    1,
    0,
    1UL,
    "bad-initial",
  )
  assert_true(invalid_initial is Err(@kernel.KernelErrorInvalidConfiguration))
  let invalid_steps = @kernel.run_mh_asymmetric(
    good, flat_target, 1, initial, 1, 0, 0, 1UL, "bad-steps",
  )
  assert_true(invalid_steps is Err(@kernel.KernelErrorInvalidConfiguration))
  let invalid_burn = @kernel.run_mh_asymmetric(
    good, flat_target, 1, initial, 1, 1, -1, 1UL, "bad-burn",
  )
  assert_true(invalid_burn is Err(@kernel.KernelErrorInvalidConfiguration))
  let invalid_proposal = @kernel.run_mh_asymmetric(
    @kernel.AsymmetricRandomWalkProposal::new(1, asym_test_nan(), 1.0),
    flat_target,
    1,
    initial,
    1,
    1,
    0,
    1UL,
    "bad-proposal",
  )
  assert_true(invalid_proposal is Err(@kernel.KernelErrorInvalidConfiguration))
  let invalid_initial_nan = @kernel.run_mh_asymmetric(
    good,
    flat_target,
    1,
    FixedArray::from_array([asym_test_nan()]),
    1,
    1,
    0,
    1UL,
    "bad-initial-nan",
  )
  assert_true(
    invalid_initial_nan is Err(@kernel.KernelErrorInvalidConfiguration),
  )
}
