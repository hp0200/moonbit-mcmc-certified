///|
/// Deterministic convergence diagnostics for multi-chain MCMC output.
///
/// This module computes split R-hat, an autocorrelation-based effective sample
/// size (ESS) with Geyer's initial positive sequence, and Monte Carlo standard
/// error (MCSE) point estimates. These are finite-sample point estimates and
/// heuristic trust flags, not formal statistical certificates or machine-checked
/// proofs.

///|
const R_HAT_TRUST_THRESHOLD : Double = 1.01

///|
const ESS_TRUST_THRESHOLD : Double = 400.0

///|
fn diag_nan() -> Double {
  0x7FF8000000000000UL.reinterpret_as_double()
}

///|
/// Trust classification for one parameter or for an entire diagnostic report.
pub(all) enum DiagnosticStatus {
  DiagnosticTrusted
  DiagnosticLowEss
  DiagnosticHighRhat
  DiagnosticDegenerateVariance
  DiagnosticNonFinite
  DiagnosticInsufficientSamples
}

///|
pub fn DiagnosticStatus::is_trusted(self : DiagnosticStatus) -> Bool {
  match self {
    DiagnosticTrusted => true
    _ => false
  }
}

///|
pub fn DiagnosticStatus::label(self : DiagnosticStatus) -> String {
  match self {
    DiagnosticTrusted => "trusted"
    DiagnosticLowEss => "low_ess"
    DiagnosticHighRhat => "high_rhat"
    DiagnosticDegenerateVariance => "degenerate_variance"
    DiagnosticNonFinite => "non_finite"
    DiagnosticInsufficientSamples => "insufficient_samples"
  }
}

///|
fn status_severity(status : DiagnosticStatus) -> Int32 {
  match status {
    DiagnosticTrusted => 0
    DiagnosticLowEss => 1
    DiagnosticHighRhat => 2
    DiagnosticDegenerateVariance => 3
    DiagnosticNonFinite => 4
    DiagnosticInsufficientSamples => 5
  }
}

///|
fn worse_status(a : DiagnosticStatus, b : DiagnosticStatus) -> DiagnosticStatus {
  if status_severity(a) >= status_severity(b) {
    a
  } else {
    b
  }
}

///|
pub fn r_hat_trust_threshold() -> Double {
  R_HAT_TRUST_THRESHOLD
}

///|
pub fn ess_trust_threshold() -> Double {
  ESS_TRUST_THRESHOLD
}

///|
/// Point estimates and trust classification for one parameter.
pub struct ParameterDiagnostic {
  priv r_hat : Double
  priv ess : Double
  priv mcse : Double
  priv status : DiagnosticStatus
}

///|
pub fn ParameterDiagnostic::r_hat(self : ParameterDiagnostic) -> Double {
  self.r_hat
}

///|
pub fn ParameterDiagnostic::ess(self : ParameterDiagnostic) -> Double {
  self.ess
}

///|
pub fn ParameterDiagnostic::mcse(self : ParameterDiagnostic) -> Double {
  self.mcse
}

///|
pub fn ParameterDiagnostic::status(
  self : ParameterDiagnostic,
) -> DiagnosticStatus {
  self.status
}

///|
/// Structured diagnostic report for all parameters in a chain container.
pub struct DiagnosticReport {
  priv parameters : FixedArray[ParameterDiagnostic]
  priv overall : DiagnosticStatus
  priv n_chains : Int32
  priv n_steps : Int32
  priv n_params : Int32
  priv r_hat_threshold : Double
  priv ess_threshold : Double
}

///|
pub fn DiagnosticReport::n_chains(self : DiagnosticReport) -> Int32 {
  self.n_chains
}

///|
pub fn DiagnosticReport::n_steps(self : DiagnosticReport) -> Int32 {
  self.n_steps
}

///|
pub fn DiagnosticReport::n_params(self : DiagnosticReport) -> Int32 {
  self.n_params
}

///|
pub fn DiagnosticReport::r_hat_threshold(self : DiagnosticReport) -> Double {
  self.r_hat_threshold
}

///|
pub fn DiagnosticReport::ess_threshold(self : DiagnosticReport) -> Double {
  self.ess_threshold
}

///|
pub fn DiagnosticReport::overall_status(
  self : DiagnosticReport,
) -> DiagnosticStatus {
  self.overall
}

///|
pub fn DiagnosticReport::is_trusted(self : DiagnosticReport) -> Bool {
  self.overall.is_trusted()
}

///|
pub fn DiagnosticReport::parameter(
  self : DiagnosticReport,
  param : Int32,
) -> ParameterDiagnostic {
  self.parameters[param]
}

///|
pub fn DiagnosticReport::r_hat(
  self : DiagnosticReport,
  param : Int32,
) -> Double {
  self.parameters[param].r_hat
}

///|
pub fn DiagnosticReport::ess(self : DiagnosticReport, param : Int32) -> Double {
  self.parameters[param].ess
}

///|
pub fn DiagnosticReport::mcse(self : DiagnosticReport, param : Int32) -> Double {
  self.parameters[param].mcse
}

///|
pub fn DiagnosticReport::status(
  self : DiagnosticReport,
  param : Int32,
) -> DiagnosticStatus {
  self.parameters[param].status
}

///|
/// Bit-exact comparison of all report fields.
pub fn DiagnosticReport::bitwise_equal(
  self : DiagnosticReport,
  other : DiagnosticReport,
) -> Bool {
  if self.n_chains != other.n_chains ||
    self.n_steps != other.n_steps ||
    self.n_params != other.n_params {
    return false
  }
  if status_severity(self.overall) != status_severity(other.overall) ||
    self.r_hat_threshold.reinterpret_as_uint64() !=
    other.r_hat_threshold.reinterpret_as_uint64() ||
    self.ess_threshold.reinterpret_as_uint64() !=
    other.ess_threshold.reinterpret_as_uint64() {
    return false
  }
  for i in 0..<self.parameters.length() {
    let a = self.parameters[i]
    let b = other.parameters[i]
    if status_severity(a.status) != status_severity(b.status) ||
      a.r_hat.reinterpret_as_uint64() != b.r_hat.reinterpret_as_uint64() ||
      a.ess.reinterpret_as_uint64() != b.ess.reinterpret_as_uint64() ||
      a.mcse.reinterpret_as_uint64() != b.mcse.reinterpret_as_uint64() {
      return false
    }
  }
  true
}

///|
fn diag_mix_u64(hash : UInt64, value : UInt64) -> UInt64 {
  let mut result = hash
  for i in 0..<8 {
    let byte = (value >> (8 * i)) & 0xFFUL
    result = (result ^ byte) * 1099511628211UL
  }
  result
}

///|
/// Deterministic FNV-1a 64-bit fingerprint of the report contents.
pub fn DiagnosticReport::hash(self : DiagnosticReport) -> UInt64 {
  let mut hash = 14695981039346656037UL
  hash = diag_mix_u64(hash, self.n_chains.to_uint64())
  hash = diag_mix_u64(hash, self.n_steps.to_uint64())
  hash = diag_mix_u64(hash, self.n_params.to_uint64())
  hash = diag_mix_u64(hash, status_severity(self.overall).to_uint64())
  hash = diag_mix_u64(hash, self.r_hat_threshold.reinterpret_as_uint64())
  hash = diag_mix_u64(hash, self.ess_threshold.reinterpret_as_uint64())
  for i in 0..<self.parameters.length() {
    let parameter = self.parameters[i]
    hash = diag_mix_u64(hash, parameter.r_hat.reinterpret_as_uint64())
    hash = diag_mix_u64(hash, parameter.ess.reinterpret_as_uint64())
    hash = diag_mix_u64(hash, parameter.mcse.reinterpret_as_uint64())
    hash = diag_mix_u64(hash, status_severity(parameter.status).to_uint64())
  }
  hash
}

///|
fn split_rhat(
  chains : @chain.Chains,
  param : Int32,
  half : Int32,
) -> (Double, Double, Double, Bool, Bool) {
  // Returns (r_hat, var_hat, within_variance, degenerate, non_finite).
  let n_chains = chains.n_chains()
  let m = n_chains * 2
  let means = FixedArray::make(m, 0.0)
  let variances = FixedArray::make(m, 0.0)
  for chain in 0..<n_chains {
    for part in 0..<2 {
      let start = part * half
      let mut sum = 0.0
      for t in 0..<half {
        let value = chains.get(chain, start + t, param)
        if !@detmath.det_is_finite(value) {
          return (diag_nan(), diag_nan(), diag_nan(), false, true)
        }
        sum = sum + value
      }
      let mean = sum / half.to_double()
      let mut sum_sq = 0.0
      for t in 0..<half {
        let delta = chains.get(chain, start + t, param) - mean
        sum_sq = sum_sq + delta * delta
      }
      let index = chain * 2 + part
      means[index] = mean
      variances[index] = sum_sq / (half - 1).to_double()
    }
  }
  let mut grand_mean = 0.0
  for i in 0..<m {
    grand_mean = grand_mean + means[i]
  }
  grand_mean = grand_mean / m.to_double()
  let mut between_sum = 0.0
  for i in 0..<m {
    let delta = means[i] - grand_mean
    between_sum = between_sum + delta * delta
  }
  let between = half.to_double() / (m - 1).to_double() * between_sum
  let mut within = 0.0
  for i in 0..<m {
    within = within + variances[i]
  }
  within = within / m.to_double()
  if !@detmath.det_is_finite(between) || !@detmath.det_is_finite(within) {
    return (diag_nan(), diag_nan(), diag_nan(), false, true)
  }
  if within <= 0.0 {
    return (diag_nan(), diag_nan(), within, true, false)
  }
  let var_hat = (half - 1).to_double() / half.to_double() * within +
    between / half.to_double()
  let r_hat = @detmath.det_sqrt(var_hat / within)
  if !@detmath.det_is_finite(r_hat) || !@detmath.det_is_finite(var_hat) {
    return (diag_nan(), diag_nan(), within, false, true)
  }
  (r_hat, var_hat, within, false, false)
}

///|
fn chain_means_and_gamma0(
  chains : @chain.Chains,
  param : Int32,
  n_steps : Int32,
) -> (FixedArray[Double], FixedArray[Double], Bool) {
  let n_chains = chains.n_chains()
  let means = FixedArray::make(n_chains, 0.0)
  let gamma0 = FixedArray::make(n_chains, 0.0)
  let n = n_steps.to_double()
  for chain in 0..<n_chains {
    let mut sum = 0.0
    for t in 0..<n_steps {
      let value = chains.get(chain, t, param)
      if !@detmath.det_is_finite(value) {
        return (means, gamma0, false)
      }
      sum = sum + value
    }
    let mean = sum / n
    let mut sum_sq = 0.0
    for t in 0..<n_steps {
      let delta = chains.get(chain, t, param) - mean
      sum_sq = sum_sq + delta * delta
    }
    means[chain] = mean
    gamma0[chain] = sum_sq / n
  }
  (means, gamma0, true)
}

///|
fn pooled_autocorrelation(
  chains : @chain.Chains,
  param : Int32,
  means : FixedArray[Double],
  gamma0 : FixedArray[Double],
  lag : Int32,
) -> Double {
  let n_chains = chains.n_chains()
  let n_steps = chains.n_steps()
  let denominator = (n_steps - lag).to_double()
  let mut total = 0.0
  for chain in 0..<n_chains {
    let base = gamma0[chain]
    if base <= 0.0 {
      total = total + (if lag == 0 { 1.0 } else { 0.0 })
    } else {
      let mean = means[chain]
      let mut covariance = 0.0
      for t in 0..<(n_steps - lag) {
        let a = chains.get(chain, t, param) - mean
        let b = chains.get(chain, t + lag, param) - mean
        covariance = covariance + a * b
      }
      covariance = covariance / denominator
      total = total + covariance / base
    }
  }
  total / n_chains.to_double()
}

///|
fn compute_ess(chains : @chain.Chains, param : Int32) -> Double {
  let n_steps = chains.n_steps()
  let n_chains = chains.n_chains()
  let (means, gamma0, finite) = chain_means_and_gamma0(chains, param, n_steps)
  if !finite {
    return diag_nan()
  }
  let mut total_gamma0 = 0.0
  for i in 0..<gamma0.length() {
    total_gamma0 = total_gamma0 + gamma0[i]
  }
  if total_gamma0 <= 0.0 {
    return diag_nan()
  }
  let mut pair_sum = 0.0
  let mut pair_index = 0
  while pair_index * 2 < n_steps {
    let even_lag = pair_index * 2
    let rho_even = pooled_autocorrelation(
      chains, param, means, gamma0, even_lag,
    )
    let odd_lag = even_lag + 1
    let rho_odd = if odd_lag < n_steps {
      pooled_autocorrelation(chains, param, means, gamma0, odd_lag)
    } else {
      0.0
    }
    let pair = rho_even + rho_odd
    if pair <= 0.0 {
      break
    }
    pair_sum = pair_sum + pair
    pair_index = pair_index + 1
  }
  let mut tau = -1.0 + 2.0 * pair_sum
  if tau < 1.0 {
    tau = 1.0
  }
  let ess = (n_chains * n_steps).to_double() / tau
  if !@detmath.det_is_finite(ess) {
    diag_nan()
  } else {
    ess
  }
}

///|
fn insufficient_parameter(status : DiagnosticStatus) -> ParameterDiagnostic {
  { r_hat: diag_nan(), ess: diag_nan(), mcse: diag_nan(), status, }
}

///|
fn analyze_parameter(
  chains : @chain.Chains,
  param : Int32,
  half : Int32,
) -> ParameterDiagnostic {
  let (r_hat, var_hat, _within, degenerate, non_finite) = split_rhat(
    chains, param, half,
  )
  if non_finite {
    return insufficient_parameter(DiagnosticNonFinite)
  }
  if degenerate {
    return insufficient_parameter(DiagnosticDegenerateVariance)
  }
  let ess = compute_ess(chains, param)
  if !@detmath.det_is_finite(ess) || ess <= 0.0 {
    return insufficient_parameter(DiagnosticDegenerateVariance)
  }
  let mcse = @detmath.det_sqrt(var_hat / ess)
  if !@detmath.det_is_finite(mcse) || !@detmath.det_is_finite(r_hat) {
    return insufficient_parameter(DiagnosticNonFinite)
  }
  let status = if r_hat > R_HAT_TRUST_THRESHOLD {
    DiagnosticHighRhat
  } else if ess < ESS_TRUST_THRESHOLD {
    DiagnosticLowEss
  } else {
    DiagnosticTrusted
  }
  { r_hat, ess, mcse, status, }
}

///|
/// Compute split R-hat, ESS, MCSE, and trust flags for every parameter.
///
/// Requires at least two chains and at least four recorded steps per chain.
/// Smaller inputs return `DiagnosticInsufficientSamples` with NaN metrics.
pub fn diagnose(chains : @chain.Chains) -> DiagnosticReport {
  let n_chains = chains.n_chains()
  let n_steps = chains.n_steps()
  let n_params = chains.n_params()
  let insufficient = n_chains < 2 || n_steps < 4
  let half = n_steps / 2
  let parameters = FixedArray::make(
    n_params,
    insufficient_parameter(DiagnosticTrusted),
  )
  let mut overall = DiagnosticTrusted
  for param in 0..<n_params {
    let result = if insufficient {
      insufficient_parameter(DiagnosticInsufficientSamples)
    } else {
      analyze_parameter(chains, param, half)
    }
    parameters[param] = result
    overall = worse_status(overall, result.status)
  }
  {
    parameters,
    overall,
    n_chains,
    n_steps,
    n_params,
    r_hat_threshold: R_HAT_TRUST_THRESHOLD,
    ess_threshold: ESS_TRUST_THRESHOLD,
  }
}
