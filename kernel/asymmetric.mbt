///|
/// Asymmetric proposal Metropolis-Hastings support.
///
/// The acceptance ratio explicitly includes the forward and reverse proposal
/// density ratio:
/// `alpha = min(1, exp(log_target(proposed) - log_target(current)
///   + log_q_reverse - log_q_forward))`.
/// Implementations use only the deterministic RNG in `rng` and deterministic
/// math in `detmath`; no platform random source or platform `libm` is called.

///|
fn asymmetric_nan() -> Double {
  0x7FF8000000000000UL.reinterpret_as_double()
}

///|
fn asymmetric_neg_inf() -> Double {
  0xFFF0000000000000UL.reinterpret_as_double()
}

///|
pub(open) trait AsymmetricProposalStrategy {
  fn propose(Self, FixedArray[Double], @rng.Rng) -> FixedArray[Double]
  fn log_q(Self, FixedArray[Double], FixedArray[Double]) -> Double
  fn validate(Self) -> Bool
}

///|
/// Asymmetric uniform random-walk proposal on
/// `[-left_scale, +right_scale]^dim`.
///
/// Each coordinate adds an independent uniform increment; when
/// `left_scale != right_scale` the proposal is asymmetric. The analytic log
/// density is `-dim * det_log(left_scale + right_scale)` inside the support
/// and `-infinity` (zero density) outside it.
pub struct AsymmetricRandomWalkProposal {
  priv dim : Int32
  priv left_scale : Double
  priv right_scale : Double
  priv valid : Bool
  priv log_normalizer : Double
}

///|
pub fn AsymmetricRandomWalkProposal::new(
  dim : Int32,
  left_scale : Double,
  right_scale : Double,
) -> AsymmetricRandomWalkProposal {
  let total = left_scale + right_scale
  let mut valid = dim > 0 &&
    @detmath.det_is_finite(left_scale) &&
    @detmath.det_is_finite(right_scale) &&
    left_scale > 0.0 &&
    right_scale > 0.0 &&
    @detmath.det_is_finite(total) &&
    total > 0.0
  let mut log_normalizer = 0.0
  if valid {
    log_normalizer = -dim.to_double() * @detmath.det_log(total)
    if !@detmath.det_is_finite(log_normalizer) {
      valid = false
      log_normalizer = 0.0
    }
  }
  { dim, left_scale, right_scale, valid, log_normalizer, }
}

///|
pub fn AsymmetricRandomWalkProposal::dim(
  self : AsymmetricRandomWalkProposal,
) -> Int32 {
  self.dim
}

///|
pub fn AsymmetricRandomWalkProposal::left_scale(
  self : AsymmetricRandomWalkProposal,
) -> Double {
  self.left_scale
}

///|
pub fn AsymmetricRandomWalkProposal::right_scale(
  self : AsymmetricRandomWalkProposal,
) -> Double {
  self.right_scale
}

///|
pub fn AsymmetricRandomWalkProposal::is_valid(
  self : AsymmetricRandomWalkProposal,
) -> Bool {
  self.valid
}

///|
pub impl AsymmetricProposalStrategy for AsymmetricRandomWalkProposal with fn propose(
  self,
  current,
  rng,
) {
  let proposed = FixedArray::make(self.dim, 0.0)
  let range = self.left_scale + self.right_scale
  for i in 0..<self.dim {
    let delta = rng.uniform_open01() * range - self.left_scale
    proposed[i] = current[i] + delta
  }
  proposed
}

///|
pub impl AsymmetricProposalStrategy for AsymmetricRandomWalkProposal with fn log_q(
  self,
  from,
  to,
) {
  if !self.valid || from.length() != self.dim || to.length() != self.dim {
    return asymmetric_nan()
  }
  for i in 0..<self.dim {
    if !@detmath.det_is_finite(from[i]) || !@detmath.det_is_finite(to[i]) {
      return asymmetric_nan()
    }
  }
  for i in 0..<self.dim {
    let delta = to[i] - from[i]
    if delta < -self.left_scale || delta > self.right_scale {
      return asymmetric_neg_inf()
    }
  }
  self.log_normalizer
}

///|
pub impl AsymmetricProposalStrategy for AsymmetricRandomWalkProposal with fn validate(
  self,
) {
  self.valid
}

///|
/// Deterministic asymmetric Metropolis-Hastings acceptance decision.
///
/// NaN and `+infinity` proposal log densities are invalid and reported as
/// `KernelErrorInvalidProposalDensity`. `-infinity` denotes zero proposal
/// density and rejects the proposal. A NaN target log-ratio (for example both
/// states having `-infinity` target density) is deterministically rejected.
fn asymmetric_mh_accept(
  current_log : Double,
  proposed_log : Double,
  log_q_forward : Double,
  log_q_reverse : Double,
  u : Double,
) -> Result[Bool, KernelError] {
  if !valid_log_target(log_q_forward) || !valid_log_target(log_q_reverse) {
    return Err(KernelErrorInvalidProposalDensity)
  }
  if @detmath.det_is_infinite(log_q_forward) ||
    @detmath.det_is_infinite(log_q_reverse) {
    return Ok(false)
  }
  let log_ratio = proposed_log - current_log + log_q_reverse - log_q_forward
  if @detmath.det_is_nan(log_ratio) {
    return Ok(false)
  }
  if log_ratio >= 0.0 {
    return Ok(true)
  }
  Ok(u < @detmath.det_exp(log_ratio))
}

///|
/// Run independent Metropolis-Hastings chains with an asymmetric proposal.
///
/// The proposal must expose `log_q(from, to)` for both directions; the
/// acceptance ratio uses `log_target(proposed) - log_target(current) +
/// log_q(proposed, current) - log_q(current, proposed)`. Configuration,
/// burn-in, per-chain seed derivation, finite-state checks, and chain storage
/// follow `run_mh` conventions.
pub fn[P : AsymmetricProposalStrategy] run_mh_asymmetric(
  proposal : P,
  log_target : (FixedArray[Double]) -> Double,
  dim : Int32,
  initial : FixedArray[Double],
  n_chains : Int32,
  n_steps : Int32,
  burn_in : Int32,
  seed : UInt64,
  model_name : String,
) -> Result[@chain.Chains, KernelError] {
  if dim <= 0 ||
    initial.length() != dim ||
    n_chains <= 0 ||
    n_steps <= 0 ||
    burn_in < 0 {
    return Err(KernelErrorInvalidConfiguration)
  }
  if !validate_state(initial) || !proposal.validate() {
    return Err(KernelErrorInvalidConfiguration)
  }
  let metadata = @chain.ChainMetadata::new(
    seed, model_name, "asymmetric-metropolis-hastings",
  )
  let chains = match @chain.Chains::zeros(n_chains, n_steps, dim, metadata) {
    Some(value) => value
    None => return Err(KernelErrorInvalidConfiguration)
  }
  for chain_index in 0..<n_chains {
    let rng = @rng.Rng::from_seed(chain_seed(seed, chain_index))
    let current = FixedArray::make(dim, 0.0)
    copy_state(current, initial)
    let mut current_log = log_target(current)
    if !valid_log_target(current_log) {
      return Err(KernelErrorNonFiniteTarget)
    }
    for _ in 0..<burn_in {
      let proposed = proposal.propose(current, rng)
      if proposed.length() != dim {
        return Err(KernelErrorDimensionMismatch)
      }
      if !validate_state(proposed) {
        return Err(KernelErrorNonFiniteProposal)
      }
      let proposed_log = log_target(proposed)
      if !valid_log_target(proposed_log) {
        return Err(KernelErrorNonFiniteTarget)
      }
      let log_q_forward = proposal.log_q(current, proposed)
      let log_q_reverse = proposal.log_q(proposed, current)
      let uniform = rng.uniform_open01()
      let accepted = match
        asymmetric_mh_accept(
          current_log, proposed_log, log_q_forward, log_q_reverse, uniform,
        ) {
        Ok(value) => value
        Err(error) => return Err(error)
      }
      if accepted {
        copy_state(current, proposed)
        current_log = proposed_log
      }
    }
    for step in 0..<n_steps {
      let proposed = proposal.propose(current, rng)
      if proposed.length() != dim {
        return Err(KernelErrorDimensionMismatch)
      }
      if !validate_state(proposed) {
        return Err(KernelErrorNonFiniteProposal)
      }
      let proposed_log = log_target(proposed)
      if !valid_log_target(proposed_log) {
        return Err(KernelErrorNonFiniteTarget)
      }
      let log_q_forward = proposal.log_q(current, proposed)
      let log_q_reverse = proposal.log_q(proposed, current)
      let uniform = rng.uniform_open01()
      let accepted = match
        asymmetric_mh_accept(
          current_log, proposed_log, log_q_forward, log_q_reverse, uniform,
        ) {
        Ok(value) => value
        Err(error) => return Err(error)
      }
      if accepted {
        copy_state(current, proposed)
        current_log = proposed_log
      }
      for param in 0..<dim {
        chains.set(chain_index, step, param, current[param])
      }
    }
  }
  Ok(chains)
}
