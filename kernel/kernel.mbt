///|
/// Minimal deterministic MCMC kernels.
///
/// Both Metropolis-Hastings and Gibbs implementations use only the
/// deterministic RNG in `rng`, deterministic math in `detmath`, and the chain
/// container in `chain`. No platform random source or platform `libm` function
/// is called.

///|
pub(all) enum KernelError {
  KernelErrorInvalidConfiguration
  KernelErrorDimensionMismatch
  KernelErrorNonFiniteTarget
  KernelErrorNonFiniteProposal
  KernelErrorInvalidObservation
  KernelErrorInvalidProposalDensity
}

///|
/// Symmetric proposal strategy for random-walk Metropolis-Hastings.
///
/// Implementations must satisfy `q(x' | x) = q(x | x')`; asymmetric
/// Metropolis-Hastings proposals are not covered by this M0 interface.
pub(open) trait ProposalStrategy {
  fn propose(Self, FixedArray[Double], @rng.Rng) -> FixedArray[Double]
}

///|
/// Independent uniform increment proposal on `[-scale, +scale]^dim`.
pub struct RandomWalkProposal {
  priv dim : Int32
  priv scale : Double
}

///|
pub fn RandomWalkProposal::new(
  dim : Int32,
  scale : Double,
) -> RandomWalkProposal {
  { dim, scale, }
}

///|
pub fn RandomWalkProposal::dim(self : RandomWalkProposal) -> Int32 {
  self.dim
}

///|
pub fn RandomWalkProposal::scale(self : RandomWalkProposal) -> Double {
  self.scale
}

///|
pub impl ProposalStrategy for RandomWalkProposal with fn propose(
  self,
  current,
  rng,
) {
  let proposed = FixedArray::make(self.dim, 0.0)
  for i in 0..<self.dim {
    let delta = (2.0 * rng.uniform_open01() - 1.0) * self.scale
    proposed[i] = current[i] + delta
  }
  proposed
}

///|
fn valid_log_target(value : Double) -> Bool {
  !@detmath.det_is_nan(value) &&
  !(value > 0.0 && @detmath.det_is_infinite(value))
}

///|
fn mh_accept(current_log : Double, proposed_log : Double, u : Double) -> Bool {
  let log_ratio = proposed_log - current_log
  if @detmath.det_is_nan(log_ratio) {
    return false
  }
  if log_ratio >= 0.0 {
    return true
  }
  u < @detmath.det_exp(log_ratio)
}

///|
fn copy_state(dst : FixedArray[Double], src : FixedArray[Double]) -> Unit {
  for i in 0..<dst.length() {
    dst[i] = src[i]
  }
}

///|
fn validate_state(state : FixedArray[Double]) -> Bool {
  for i in 0..<state.length() {
    if !@detmath.det_is_finite(state[i]) {
      return false
    }
  }
  true
}

///|
fn chain_seed(seed : UInt64, chain_index : Int32) -> UInt64 {
  @rng.splitmix64(seed + 0x9E3779B97F4A7C15UL * (chain_index.to_uint64() + 1UL))
}

///|
/// Run independent random-walk Metropolis-Hastings chains.
///
/// `log_target` must return the log target density up to an additive constant.
/// `-infinity` denotes zero density; NaN and `+infinity` are rejected.
pub fn[P : ProposalStrategy] run_mh(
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
  if !validate_state(initial) {
    return Err(KernelErrorInvalidConfiguration)
  }
  let metadata = @chain.ChainMetadata::new(
    seed, model_name, "metropolis-hastings",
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
      let uniform = rng.uniform_open01()
      if mh_accept(current_log, proposed_log, uniform) {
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
      let uniform = rng.uniform_open01()
      if mh_accept(current_log, proposed_log, uniform) {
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

///|
/// Full-sweep Gibbs sampler strategy.
///
/// One call to `sweep` must replace `state` in place with a draw from the
/// full conditional sweep of the target distribution. State vectors are
/// plain doubles so that the kernel remains independent of any model package.
pub(open) trait GibbsSampler {
  fn sweep(Self, FixedArray[Double], @rng.Rng) -> Unit
}

///|
fn validate_observation(observation : FixedArray[Double]) -> Bool {
  if observation.length() <= 0 {
    return false
  }
  validate_state(observation)
}

///|
/// Run independent Gibbs chains and record an observed summary vector.
///
/// `observe` maps the full sampler state to the parameter vector stored in
/// each output chain (for example, magnetization and energy for a spin model).
pub fn[G : GibbsSampler] run_gibbs_observed(
  sampler : G,
  dim : Int32,
  initial : FixedArray[Double],
  n_chains : Int32,
  n_steps : Int32,
  burn_in : Int32,
  seed : UInt64,
  model_name : String,
  observe : (FixedArray[Double]) -> FixedArray[Double],
) -> Result[@chain.Chains, KernelError] {
  if dim <= 0 ||
    initial.length() != dim ||
    n_chains <= 0 ||
    n_steps <= 0 ||
    burn_in < 0 {
    return Err(KernelErrorInvalidConfiguration)
  }
  if !validate_state(initial) {
    return Err(KernelErrorInvalidConfiguration)
  }
  let initial_observation = observe(initial)
  if !validate_observation(initial_observation) {
    return Err(KernelErrorInvalidObservation)
  }
  let n_params = initial_observation.length()
  let metadata = @chain.ChainMetadata::new(seed, model_name, "gibbs")
  let chains = match
    @chain.Chains::zeros(n_chains, n_steps, n_params, metadata) {
    Some(value) => value
    None => return Err(KernelErrorInvalidConfiguration)
  }
  for chain_index in 0..<n_chains {
    let rng = @rng.Rng::from_seed(chain_seed(seed, chain_index))
    let state = FixedArray::make(dim, 0.0)
    copy_state(state, initial)
    for _ in 0..<burn_in {
      sampler.sweep(state, rng)
      if !validate_state(state) {
        return Err(KernelErrorNonFiniteProposal)
      }
    }
    for step in 0..<n_steps {
      sampler.sweep(state, rng)
      if !validate_state(state) {
        return Err(KernelErrorNonFiniteProposal)
      }
      let observation = observe(state)
      if observation.length() != n_params || !validate_observation(observation) {
        return Err(KernelErrorInvalidObservation)
      }
      for param in 0..<n_params {
        chains.set(chain_index, step, param, observation[param])
      }
    }
  }
  Ok(chains)
}

///|
/// Run independent Gibbs chains and record the full sampler state.
pub fn[G : GibbsSampler] run_gibbs(
  sampler : G,
  dim : Int32,
  initial : FixedArray[Double],
  n_chains : Int32,
  n_steps : Int32,
  burn_in : Int32,
  seed : UInt64,
  model_name : String,
) -> Result[@chain.Chains, KernelError] {
  run_gibbs_observed(
    sampler,
    dim,
    initial,
    n_chains,
    n_steps,
    burn_in,
    seed,
    model_name,
    fn(state : FixedArray[Double]) -> FixedArray[Double] {
      let out = FixedArray::make(state.length(), 0.0)
      copy_state(out, state)
      out
    },
  )
}
