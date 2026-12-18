///|
/// End-to-end M0 experiments that combine RNG, deterministic math, kernels,
/// chain storage, and diagnostics.

///|
pub struct ExperimentResult {
  priv chains : @chain.Chains
  priv report : @diag.DiagnosticReport
  priv chain_hash : UInt64
  priv diagnostic_hash : UInt64
}

///|
pub fn ExperimentResult::chains(self : ExperimentResult) -> @chain.Chains {
  self.chains
}

///|
pub fn ExperimentResult::report(
  self : ExperimentResult,
) -> @diag.DiagnosticReport {
  self.report
}

///|
pub fn ExperimentResult::chain_hash(self : ExperimentResult) -> UInt64 {
  self.chain_hash
}

///|
pub fn ExperimentResult::diagnostic_hash(self : ExperimentResult) -> UInt64 {
  self.diagnostic_hash
}

///|
pub fn ExperimentResult::is_trusted(self : ExperimentResult) -> Bool {
  self.report.is_trusted()
}

///|
fn build_result(chains : @chain.Chains) -> ExperimentResult {
  let report = @diag.diagnose(chains)
  let chain_hash = chains.hash()
  let diagnostic_hash = report.hash()
  { chains, report, chain_hash, diagnostic_hash, }
}

///|
/// Unnormalized log density of a 2D isotropic Gaussian target with mean
/// `(0.5, -1.0)` and unit variance in each coordinate.
pub fn gaussian_2d_log_density(state : FixedArray[Double]) -> Double {
  let dx = state[0] - 0.5
  let dy = state[1] + 1.0
  -0.5 * (dx * dx + dy * dy)
}

///|
/// Run four independent random-walk Metropolis-Hastings chains on the 2D
/// Gaussian target and diagnose the result.
pub fn run_gaussian_mh(
  seed : UInt64,
  n_chains : Int32,
  n_steps : Int32,
  burn_in : Int32,
) -> Result[ExperimentResult, @kernel.KernelError] {
  let proposal = @kernel.RandomWalkProposal::new(2, 1.1)
  let initial = FixedArray::from_array([0.0, 0.0])
  let chains = match
    @kernel.run_mh(
      proposal, gaussian_2d_log_density, 2, initial, n_chains, n_steps, burn_in,
      seed, "gaussian-2d",
    ) {
    Ok(value) => value
    Err(error) => return Err(error)
  }
  Ok(build_result(chains))
}

///|
/// Checkerboard Gibbs sampler for the 2D Ising model with periodic boundary
/// conditions and unit coupling. The Hamiltonian is
/// `H = -sum_{<ij>} s_i s_j` with spins `s_i in {-1, +1}`.
pub struct IsingGibbs {
  priv size : Int32
  priv beta : Double
}

///|
pub fn IsingGibbs::new(size : Int32, beta : Double) -> IsingGibbs {
  { size, beta, }
}

///|
pub fn IsingGibbs::size(self : IsingGibbs) -> Int32 {
  self.size
}

///|
pub fn IsingGibbs::beta(self : IsingGibbs) -> Double {
  self.beta
}

///|
pub impl @kernel.GibbsSampler for IsingGibbs with fn sweep(self, state, rng) {
  let n = self.size
  for parity in 0..<2 {
    for y in 0..<n {
      for x in 0..<n {
        if ((x + y) & 1) == parity {
          let xm = if x == 0 { n - 1 } else { x - 1 }
          let xp = if x + 1 == n { 0 } else { x + 1 }
          let ym = if y == 0 { n - 1 } else { y - 1 }
          let yp = if y + 1 == n { 0 } else { y + 1 }
          let field = state[y * n + xm] +
            state[y * n + xp] +
            state[ym * n + x] +
            state[yp * n + x]
          let p_plus = 1.0 / (1.0 + @detmath.det_exp(-2.0 * self.beta * field))
          state[y * n + x] = if rng.uniform_open01() < p_plus {
            1.0
          } else {
            -1.0
          }
        }
      }
    }
  }
}

///|
/// Compute per-site magnetization and energy for an Ising spin configuration.
pub fn ising_observables(
  state : FixedArray[Double],
  size : Int32,
) -> FixedArray[Double] {
  let n_sites = size * size
  let mut magnetization_sum = 0.0
  let mut energy_sum = 0.0
  for y in 0..<size {
    for x in 0..<size {
      let spin = state[y * size + x]
      magnetization_sum = magnetization_sum + spin
      let xp = if x + 1 == size { 0 } else { x + 1 }
      let yp = if y + 1 == size { 0 } else { y + 1 }
      energy_sum = energy_sum +
        spin * state[y * size + xp] +
        spin * state[yp * size + x]
    }
  }
  FixedArray::from_array([
    magnetization_sum / n_sites.to_double(),
    -energy_sum / n_sites.to_double(),
  ])
}

///|
/// Run independent checkerboard Gibbs chains on a 2D Ising model, recording
/// magnetization and energy per site, and diagnose the result.
pub fn run_ising_gibbs(
  seed : UInt64,
  n_chains : Int32,
  n_steps : Int32,
  burn_in : Int32,
  size : Int32,
  beta : Double,
) -> Result[ExperimentResult, @kernel.KernelError] {
  if size < 2 || !@detmath.det_is_finite(beta) || beta < 0.0 {
    return Err(@kernel.KernelErrorInvalidConfiguration)
  }
  let n_sites = size * size
  let initial = FixedArray::make(n_sites, 1.0)
  let chains = match
    @kernel.run_gibbs_observed(
      IsingGibbs::new(size, beta),
      n_sites,
      initial,
      n_chains,
      n_steps,
      burn_in,
      seed,
      "ising-2d",
      fn(state : FixedArray[Double]) -> FixedArray[Double] {
        ising_observables(state, size)
      },
    ) {
    Ok(value) => value
    Err(error) => return Err(error)
  }
  Ok(build_result(chains))
}
