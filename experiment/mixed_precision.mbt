///|
/// Mixed-precision error propagation experiments.
///
/// Reduced precision modes are deterministic software simulations implemented
/// with integer bit operations on IEEE-754 encodings. They are not hardware
/// f16/f32 arithmetic and do not depend on platform `Float` or `libm`
/// behavior. Diagnostic intervals come from `diagnose_certified` and remain
/// engineering interval enclosures, not formal proofs.

///|
pub(all) enum PrecisionMode {
  PrecisionF64
  PrecisionSimF32
  PrecisionSimF16
}

///|
pub fn PrecisionMode::label(self : PrecisionMode) -> String {
  match self {
    PrecisionF64 => "f64"
    PrecisionSimF32 => "sim_f32"
    PrecisionSimF16 => "sim_f16"
  }
}

///|
fn precision_mode_from_label(label : String) -> PrecisionMode? {
  if label == "f64" {
    Some(PrecisionF64)
  } else if label == "sim_f32" {
    Some(PrecisionSimF32)
  } else if label == "sim_f16" {
    Some(PrecisionSimF16)
  } else {
    None
  }
}

///|
pub(all) enum MixedPrecisionModel {
  Gaussian2DMH
  Ising2DGibbs
}

///|
pub fn MixedPrecisionModel::label(self : MixedPrecisionModel) -> String {
  match self {
    Gaussian2DMH => "gaussian_2d_mh"
    Ising2DGibbs => "ising_2d_gibbs"
  }
}

///|
fn mixed_precision_model_from_label(label : String) -> MixedPrecisionModel? {
  if label == "gaussian_2d_mh" {
    Some(Gaussian2DMH)
  } else if label == "ising_2d_gibbs" {
    Some(Ising2DGibbs)
  } else {
    None
  }
}

///|
pub fn MixedPrecisionModel::kernel_label(self : MixedPrecisionModel) -> String {
  match self {
    Gaussian2DMH => "metropolis-hastings"
    Ising2DGibbs => "gibbs"
  }
}

///|
fn mixed_acceptance_scope(model : MixedPrecisionModel) -> String {
  match model {
    Gaussian2DMH => "mh_post_burn_in"
    Ising2DGibbs => "gibbs_sweep_always_accept"
  }
}

///|
pub(all) enum IntervalCoverage {
  CoverageInside
  CoverageOutside
  CoverageUnavailable
}

///|
pub fn IntervalCoverage::label(self : IntervalCoverage) -> String {
  match self {
    CoverageInside => "inside"
    CoverageOutside => "outside"
    CoverageUnavailable => "unavailable"
  }
}

///|
fn interval_coverage_from_label(label : String) -> IntervalCoverage? {
  if label == "inside" {
    Some(CoverageInside)
  } else if label == "outside" {
    Some(CoverageOutside)
  } else if label == "unavailable" {
    Some(CoverageUnavailable)
  } else {
    None
  }
}

///|
fn mixed_canonical_nan() -> Double {
  0x7FF8000000000000UL.reinterpret_as_double()
}

///|
fn quantize_significand(x : Double, keep_bits : Int32) -> Double {
  let bits = x.reinterpret_as_uint64()
  let sign = bits & 0x8000000000000000UL
  let exp = bits & 0x7FF0000000000000UL
  let frac = bits & 0x000FFFFFFFFFFFFFUL
  if exp == 0x7FF0000000000000UL {
    if frac != 0UL {
      return mixed_canonical_nan()
    }
    return x
  }
  let keep_frac_bits = keep_bits - 1
  let shift = 52 - keep_frac_bits
  if shift <= 0 {
    return x
  }
  let low_mask = (1UL << shift) - 1UL
  let half = 1UL << (shift - 1)
  let kept_mask = (1UL << keep_frac_bits) - 1UL
  let low = frac & low_mask
  let mut kept = frac >> shift
  let round_up = low > half || (low == half && (kept & 1UL) != 0UL)
  let mut new_exp = exp
  if round_up {
    kept = kept + 1UL
    if (kept & kept_mask) == 0UL && kept != 0UL {
      kept = 0UL
      let exp_value = (exp >> 52).to_int() + 1
      if exp_value >= 2047 {
        return (sign | 0x7FF0000000000000UL).reinterpret_as_double()
      }
      new_exp = exp_value.to_uint64() << 52
    }
  }
  (sign | new_exp | (kept << shift)).reinterpret_as_double()
}

///|
/// Deterministically quantize a double for the requested precision mode.
///
/// `PrecisionF64` is the identity. `PrecisionSimF32` and `PrecisionSimF16`
/// round the significand to 24 or 11 bits (including the implicit leading bit)
/// with round-to-nearest-even, preserving the sign and the Double exponent
/// range. Finite values are rounded; signed zero and infinities are preserved;
/// NaN is canonicalized to a single quiet NaN bit pattern.
pub fn quantize_precision(x : Double, mode : PrecisionMode) -> Double {
  match mode {
    PrecisionF64 => x
    PrecisionSimF32 => quantize_significand(x, 24)
    PrecisionSimF16 => quantize_significand(x, 11)
  }
}

///|
pub struct MixedPrecisionConfig {
  priv seed : UInt64
  priv model : MixedPrecisionModel
  priv precision : PrecisionMode
  priv n_chains : Int32
  priv n_steps : Int32
  priv burn_in : Int32
  priv proposal_scale : Double
  priv size : Int32
  priv beta : Double
}

///|
pub fn MixedPrecisionConfig::gaussian(
  seed : UInt64,
  precision : PrecisionMode,
  n_chains : Int32,
  n_steps : Int32,
  burn_in : Int32,
  proposal_scale : Double,
) -> MixedPrecisionConfig {
  {
    seed,
    model: Gaussian2DMH,
    precision,
    n_chains,
    n_steps,
    burn_in,
    proposal_scale,
    size: 0,
    beta: 0.0,
  }
}

///|
pub fn MixedPrecisionConfig::ising(
  seed : UInt64,
  precision : PrecisionMode,
  n_chains : Int32,
  n_steps : Int32,
  burn_in : Int32,
  size : Int32,
  beta : Double,
) -> MixedPrecisionConfig {
  {
    seed,
    model: Ising2DGibbs,
    precision,
    n_chains,
    n_steps,
    burn_in,
    proposal_scale: 0.0,
    size,
    beta,
  }
}

///|
pub fn MixedPrecisionConfig::seed(self : MixedPrecisionConfig) -> UInt64 {
  self.seed
}

///|
pub fn MixedPrecisionConfig::model(
  self : MixedPrecisionConfig,
) -> MixedPrecisionModel {
  self.model
}

///|
pub fn MixedPrecisionConfig::precision(
  self : MixedPrecisionConfig,
) -> PrecisionMode {
  self.precision
}

///|
pub fn MixedPrecisionConfig::n_chains(self : MixedPrecisionConfig) -> Int32 {
  self.n_chains
}

///|
pub fn MixedPrecisionConfig::n_steps(self : MixedPrecisionConfig) -> Int32 {
  self.n_steps
}

///|
pub fn MixedPrecisionConfig::burn_in(self : MixedPrecisionConfig) -> Int32 {
  self.burn_in
}

///|
pub fn MixedPrecisionConfig::proposal_scale(
  self : MixedPrecisionConfig,
) -> Double {
  self.proposal_scale
}

///|
pub fn MixedPrecisionConfig::size(self : MixedPrecisionConfig) -> Int32 {
  self.size
}

///|
pub fn MixedPrecisionConfig::beta(self : MixedPrecisionConfig) -> Double {
  self.beta
}

///|
pub struct MixedPrecisionParameterRecord {
  priv r_hat : Double
  priv ess : Double
  priv mcse : Double
  priv certificate_status : String
  priv certificate_reason : String
  priv underlying_status : String
  priv ess_conservative : Bool
  priv r_hat_interval : @detmath.Interval?
  priv ess_interval : @detmath.Interval?
  priv mcse_interval : @detmath.Interval?
  priv r_hat_coverage : IntervalCoverage
  priv ess_coverage : IntervalCoverage
  priv mcse_coverage : IntervalCoverage
}

///|
pub fn MixedPrecisionParameterRecord::r_hat(
  self : MixedPrecisionParameterRecord,
) -> Double {
  self.r_hat
}

///|
pub fn MixedPrecisionParameterRecord::ess(
  self : MixedPrecisionParameterRecord,
) -> Double {
  self.ess
}

///|
pub fn MixedPrecisionParameterRecord::mcse(
  self : MixedPrecisionParameterRecord,
) -> Double {
  self.mcse
}

///|
pub fn MixedPrecisionParameterRecord::certificate_status(
  self : MixedPrecisionParameterRecord,
) -> String {
  self.certificate_status
}

///|
pub fn MixedPrecisionParameterRecord::certificate_reason(
  self : MixedPrecisionParameterRecord,
) -> String {
  self.certificate_reason
}

///|
pub fn MixedPrecisionParameterRecord::underlying_status(
  self : MixedPrecisionParameterRecord,
) -> String {
  self.underlying_status
}

///|
pub fn MixedPrecisionParameterRecord::ess_conservative(
  self : MixedPrecisionParameterRecord,
) -> Bool {
  self.ess_conservative
}

///|
pub fn MixedPrecisionParameterRecord::r_hat_interval(
  self : MixedPrecisionParameterRecord,
) -> @detmath.Interval? {
  self.r_hat_interval
}

///|
pub fn MixedPrecisionParameterRecord::ess_interval(
  self : MixedPrecisionParameterRecord,
) -> @detmath.Interval? {
  self.ess_interval
}

///|
pub fn MixedPrecisionParameterRecord::mcse_interval(
  self : MixedPrecisionParameterRecord,
) -> @detmath.Interval? {
  self.mcse_interval
}

///|
pub fn MixedPrecisionParameterRecord::r_hat_coverage(
  self : MixedPrecisionParameterRecord,
) -> IntervalCoverage {
  self.r_hat_coverage
}

///|
pub fn MixedPrecisionParameterRecord::ess_coverage(
  self : MixedPrecisionParameterRecord,
) -> IntervalCoverage {
  self.ess_coverage
}

///|
pub fn MixedPrecisionParameterRecord::mcse_coverage(
  self : MixedPrecisionParameterRecord,
) -> IntervalCoverage {
  self.mcse_coverage
}

///|
pub fn interval_coverage(
  point : Double,
  interval : @detmath.Interval?,
) -> IntervalCoverage {
  match interval {
    None => CoverageUnavailable
    Some(value) =>
      if !@detmath.det_is_finite(point) {
        CoverageUnavailable
      } else if value.contains(point) {
        CoverageInside
      } else {
        CoverageOutside
      }
  }
}

///|
/// Coverage check for ESS. When `conservative` is true, the certificate only
/// claims a conservative lower bound, so only the lower endpoint is checked.
pub fn ess_interval_coverage(
  point : Double,
  interval : @detmath.Interval?,
  conservative : Bool,
) -> IntervalCoverage {
  match interval {
    None => CoverageUnavailable
    Some(value) =>
      if !@detmath.det_is_finite(point) {
        CoverageUnavailable
      } else if conservative {
        if point >= value.lo {
          CoverageInside
        } else {
          CoverageOutside
        }
      } else if value.contains(point) {
        CoverageInside
      } else {
        CoverageOutside
      }
  }
}

///|
pub struct MixedPrecisionRecord {
  priv config : MixedPrecisionConfig
  priv acceptance_rate : Double
  priv chain_hash : UInt64
  priv diagnostic_hash : UInt64
  priv overall_certificate_status : String
  priv overall_certificate_reason : String
  priv underlying_overall_status : String
  priv parameters : FixedArray[MixedPrecisionParameterRecord]
}

///|
pub fn MixedPrecisionRecord::config(
  self : MixedPrecisionRecord,
) -> MixedPrecisionConfig {
  self.config
}

///|
pub fn MixedPrecisionRecord::acceptance_rate(
  self : MixedPrecisionRecord,
) -> Double {
  self.acceptance_rate
}

///|
pub fn MixedPrecisionRecord::chain_hash(self : MixedPrecisionRecord) -> UInt64 {
  self.chain_hash
}

///|
pub fn MixedPrecisionRecord::diagnostic_hash(
  self : MixedPrecisionRecord,
) -> UInt64 {
  self.diagnostic_hash
}

///|
pub fn MixedPrecisionRecord::overall_certificate_status(
  self : MixedPrecisionRecord,
) -> String {
  self.overall_certificate_status
}

///|
pub fn MixedPrecisionRecord::overall_certificate_reason(
  self : MixedPrecisionRecord,
) -> String {
  self.overall_certificate_reason
}

///|
pub fn MixedPrecisionRecord::underlying_overall_status(
  self : MixedPrecisionRecord,
) -> String {
  self.underlying_overall_status
}

///|
pub fn MixedPrecisionRecord::n_params(self : MixedPrecisionRecord) -> Int32 {
  self.parameters.length()
}

///|
pub fn MixedPrecisionRecord::parameter(
  self : MixedPrecisionRecord,
  param : Int32,
) -> MixedPrecisionParameterRecord {
  self.parameters[param]
}

///|
fn mixed_valid_log_density(value : Double) -> Bool {
  !@detmath.det_is_nan(value) &&
  !(value > 0.0 && @detmath.det_is_infinite(value))
}

///|
fn mixed_mh_accept(
  current_log : Double,
  proposed_log : Double,
  u : Double,
) -> Bool {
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
fn mixed_chain_seed(seed : UInt64, chain_index : Int32) -> UInt64 {
  @rng.splitmix64(seed + 0x9E3779B97F4A7C15UL * (chain_index.to_uint64() + 1UL))
}

///|
fn mixed_copy_state(dst : FixedArray[Double], src : FixedArray[Double]) -> Unit {
  for i in 0..<dst.length() {
    dst[i] = src[i]
  }
}

///|
fn mixed_validate_state(state : FixedArray[Double]) -> Bool {
  for i in 0..<state.length() {
    if !@detmath.det_is_finite(state[i]) {
      return false
    }
  }
  true
}

///|
priv struct MixedSample {
  chains : @chain.Chains
  acceptance_rate : Double
}

///|
fn mixed_config_valid(config : MixedPrecisionConfig) -> Bool {
  if config.n_chains <= 0 || config.n_steps <= 0 || config.burn_in < 0 {
    return false
  }
  match config.model {
    Gaussian2DMH =>
      @detmath.det_is_finite(config.proposal_scale) &&
      config.proposal_scale > 0.0
    Ising2DGibbs =>
      config.size >= 2 &&
      @detmath.det_is_finite(config.beta) &&
      config.beta >= 0.0
  }
}

///|
fn sample_gaussian_mixed(
  config : MixedPrecisionConfig,
) -> Result[MixedSample, @kernel.KernelError] {
  let mode = config.precision
  let scale = config.proposal_scale
  let dim = 2
  let metadata = @chain.ChainMetadata::new(
    config.seed,
    "gaussian-2d",
    "metropolis-hastings",
  )
  let chains = match
    @chain.Chains::zeros(config.n_chains, config.n_steps, dim, metadata) {
    Some(value) => value
    None => return Err(@kernel.KernelErrorInvalidConfiguration)
  }
  let mut accepted = 0
  for chain_index in 0..<config.n_chains {
    let rng = @rng.Rng::from_seed(mixed_chain_seed(config.seed, chain_index))
    let current = FixedArray::make(dim, 0.0)
    for i in 0..<dim {
      current[i] = quantize_precision(0.0, mode)
    }
    let mut current_log = quantize_precision(
      gaussian_2d_log_density(current),
      mode,
    )
    if !mixed_valid_log_density(current_log) {
      return Err(@kernel.KernelErrorNonFiniteTarget)
    }
    for _ in 0..<config.burn_in {
      let proposed = FixedArray::make(dim, 0.0)
      for i in 0..<dim {
        let delta = (2.0 * rng.uniform_open01() - 1.0) * scale
        proposed[i] = quantize_precision(current[i] + delta, mode)
      }
      if !mixed_validate_state(proposed) {
        return Err(@kernel.KernelErrorNonFiniteProposal)
      }
      let proposed_log = quantize_precision(
        gaussian_2d_log_density(proposed),
        mode,
      )
      if !mixed_valid_log_density(proposed_log) {
        return Err(@kernel.KernelErrorNonFiniteTarget)
      }
      let uniform = rng.uniform_open01()
      if mixed_mh_accept(current_log, proposed_log, uniform) {
        mixed_copy_state(current, proposed)
        current_log = proposed_log
      }
    }
    for step in 0..<config.n_steps {
      let proposed = FixedArray::make(dim, 0.0)
      for i in 0..<dim {
        let delta = (2.0 * rng.uniform_open01() - 1.0) * scale
        proposed[i] = quantize_precision(current[i] + delta, mode)
      }
      if !mixed_validate_state(proposed) {
        return Err(@kernel.KernelErrorNonFiniteProposal)
      }
      let proposed_log = quantize_precision(
        gaussian_2d_log_density(proposed),
        mode,
      )
      if !mixed_valid_log_density(proposed_log) {
        return Err(@kernel.KernelErrorNonFiniteTarget)
      }
      let uniform = rng.uniform_open01()
      if mixed_mh_accept(current_log, proposed_log, uniform) {
        mixed_copy_state(current, proposed)
        current_log = proposed_log
        accepted = accepted + 1
      }
      for param in 0..<dim {
        chains.set(chain_index, step, param, current[param])
      }
    }
  }
  let total = config.n_chains * config.n_steps
  Ok({ chains, acceptance_rate: accepted.to_double() / total.to_double(), })
}

///|
fn mixed_ising_sweep(
  state : FixedArray[Double],
  size : Int32,
  beta : Double,
  rng : @rng.Rng,
  mode : PrecisionMode,
) -> Unit {
  for parity in 0..<2 {
    for y in 0..<size {
      for x in 0..<size {
        if ((x + y) & 1) == parity {
          let xm = if x == 0 { size - 1 } else { x - 1 }
          let xp = if x + 1 == size { 0 } else { x + 1 }
          let ym = if y == 0 { size - 1 } else { y - 1 }
          let yp = if y + 1 == size { 0 } else { y + 1 }
          let field = state[y * size + xm] +
            state[y * size + xp] +
            state[ym * size + x] +
            state[yp * size + x]
          let p_plus = 1.0 / (1.0 + @detmath.det_exp(-2.0 * beta * field))
          let p = quantize_precision(p_plus, mode)
          state[y * size + x] = if rng.uniform_open01() < p {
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
fn sample_ising_mixed(
  config : MixedPrecisionConfig,
) -> Result[MixedSample, @kernel.KernelError] {
  let mode = config.precision
  let size = config.size
  let beta = config.beta
  let n_sites = size * size
  let metadata = @chain.ChainMetadata::new(config.seed, "ising-2d", "gibbs")
  let chains = match
    @chain.Chains::zeros(config.n_chains, config.n_steps, 2, metadata) {
    Some(value) => value
    None => return Err(@kernel.KernelErrorInvalidConfiguration)
  }
  for chain_index in 0..<config.n_chains {
    let rng = @rng.Rng::from_seed(mixed_chain_seed(config.seed, chain_index))
    let state = FixedArray::make(n_sites, 1.0)
    for _ in 0..<config.burn_in {
      mixed_ising_sweep(state, size, beta, rng, mode)
      if !mixed_validate_state(state) {
        return Err(@kernel.KernelErrorNonFiniteProposal)
      }
    }
    for step in 0..<config.n_steps {
      mixed_ising_sweep(state, size, beta, rng, mode)
      if !mixed_validate_state(state) {
        return Err(@kernel.KernelErrorNonFiniteProposal)
      }
      let observable = ising_observables(state, size)
      for param in 0..<2 {
        let value = quantize_precision(observable[param], mode)
        if !@detmath.det_is_finite(value) {
          return Err(@kernel.KernelErrorInvalidObservation)
        }
        chains.set(chain_index, step, param, value)
      }
    }
  }
  Ok({ chains, acceptance_rate: 1.0, })
}

///|
fn mixed_empty_parameter_record() -> MixedPrecisionParameterRecord {
  {
    r_hat: 0.0,
    ess: 0.0,
    mcse: 0.0,
    certificate_status: "failed",
    certificate_reason: "non_finite_input",
    underlying_status: "non_finite",
    ess_conservative: false,
    r_hat_interval: None,
    ess_interval: None,
    mcse_interval: None,
    r_hat_coverage: CoverageUnavailable,
    ess_coverage: CoverageUnavailable,
    mcse_coverage: CoverageUnavailable,
  }
}

///|
fn build_mixed_precision_record(
  config : MixedPrecisionConfig,
  sample : MixedSample,
) -> MixedPrecisionRecord {
  let chains = sample.chains
  let diagnostic = @diag.diagnose(chains)
  let certified = @diag.diagnose_certified(chains)
  let n_params = chains.n_params()
  let parameters = FixedArray::make(n_params, mixed_empty_parameter_record())
  for param in 0..<n_params {
    let certificate = certified.parameter(param)
    let r_hat = diagnostic.r_hat(param)
    let ess = diagnostic.ess(param)
    let mcse = diagnostic.mcse(param)
    let r_hat_interval = certificate.r_hat_interval()
    let ess_interval = certificate.ess_interval()
    let mcse_interval = certificate.mcse_interval()
    let conservative = certificate.ess_conservative()
    parameters[param] = {
      r_hat,
      ess,
      mcse,
      certificate_status: certificate.status().label(),
      certificate_reason: certificate.reason().label(),
      underlying_status: certificate.underlying_status().label(),
      ess_conservative: conservative,
      r_hat_interval,
      ess_interval,
      mcse_interval,
      r_hat_coverage: interval_coverage(r_hat, r_hat_interval),
      ess_coverage: ess_interval_coverage(ess, ess_interval, conservative),
      mcse_coverage: interval_coverage(mcse, mcse_interval),
    }
  }
  {
    config,
    acceptance_rate: sample.acceptance_rate,
    chain_hash: chains.hash(),
    diagnostic_hash: diagnostic.hash(),
    overall_certificate_status: certified.overall_status().label(),
    overall_certificate_reason: certified.overall_reason().label(),
    underlying_overall_status: certified.underlying_status().label(),
    parameters,
  }
}

///|
/// Run one fixed mixed-precision configuration and capture its diagnostics,
/// certificate intervals, coverage relations, and deterministic hashes.
pub fn run_mixed_precision_record(
  config : MixedPrecisionConfig,
) -> Result[MixedPrecisionRecord, @kernel.KernelError] {
  if !mixed_config_valid(config) {
    return Err(@kernel.KernelErrorInvalidConfiguration)
  }
  let sample = match config.model {
    Gaussian2DMH =>
      match sample_gaussian_mixed(config) {
        Ok(value) => value
        Err(error) => return Err(error)
      }
    Ising2DGibbs =>
      match sample_ising_mixed(config) {
        Ok(value) => value
        Err(error) => return Err(error)
      }
  }
  Ok(build_mixed_precision_record(config, sample))
}

///|
/// Fixed configuration suite: 2D Gaussian MH and 2D Ising Gibbs under baseline
/// f64, simulated binary32, and simulated binary16 significand precision.
pub fn mixed_precision_suite_configs() -> Array[MixedPrecisionConfig] {
  [
    MixedPrecisionConfig::gaussian(2024UL, PrecisionF64, 4, 250, 50, 1.1),
    MixedPrecisionConfig::gaussian(2024UL, PrecisionSimF32, 4, 250, 50, 1.1),
    MixedPrecisionConfig::gaussian(2024UL, PrecisionSimF16, 4, 250, 50, 1.1),
    MixedPrecisionConfig::ising(4242UL, PrecisionF64, 4, 120, 20, 4, 0.3),
    MixedPrecisionConfig::ising(4242UL, PrecisionSimF32, 4, 120, 20, 4, 0.3),
    MixedPrecisionConfig::ising(4242UL, PrecisionSimF16, 4, 120, 20, 4, 0.3),
  ]
}

///|
pub fn run_mixed_precision_suite() -> Result[
  Array[MixedPrecisionRecord],
  @kernel.KernelError,
] {
  let configs = mixed_precision_suite_configs()
  let records : Array[MixedPrecisionRecord] = []
  for config in configs {
    let record = match run_mixed_precision_record(config) {
      Ok(value) => value
      Err(error) => return Err(error)
    }
    records.push(record)
  }
  Ok(records)
}

///|
fn mixed_hex16(value : UInt64) -> String {
  let chars : Array[Char] = []
  for i in 0..<16 {
    let shift = (15 - i) * 4
    let nibble = ((value >> shift) & 0xFUL).to_int()
    let code = if nibble < 10 { 48 + nibble } else { 55 + nibble }
    chars.push(code.unsafe_to_char())
  }
  String::from_array(chars[:])
}

///|
fn mixed_parse_hex_u64(text : String) -> UInt64? {
  if text.length() == 0 || text.length() > 16 {
    return None
  }
  let mut value = 0UL
  for c in text {
    let code = c.to_int()
    let digit = if code >= 48 && code <= 57 {
      code - 48
    } else if code >= 65 && code <= 70 {
      code - 55
    } else if code >= 97 && code <= 102 {
      code - 87
    } else {
      return None
    }
    value = (value << 4) | digit.to_uint64()
  }
  Some(value)
}

///|
fn mixed_parse_i32(text : String) -> Int32? {
  if text.length() == 0 {
    return None
  }
  let mut value = 0
  for c in text {
    let code = c.to_int()
    if code < 48 || code > 57 {
      return None
    }
    let digit = code - 48
    if value > 214748364 || (value == 214748364 && digit > 7) {
      return None
    }
    value = value * 10 + digit
  }
  Some(value)
}

///|
fn mixed_write_line(out : StringBuilder, key : String, value : String) -> Unit {
  out.write_string(key)
  out.write_string("=")
  out.write_string(value)
  out.write_string("\n")
}

///|
fn mixed_write_opt_interval(
  out : StringBuilder,
  key : String,
  value : @detmath.Interval?,
) -> Unit {
  match value {
    None => mixed_write_line(out, key, "none")
    Some(interval) =>
      mixed_write_line(
        out,
        key,
        "\{mixed_hex16(interval.lo.reinterpret_as_uint64())}:\{mixed_hex16(interval.hi.reinterpret_as_uint64())}",
      )
  }
}

///|
/// Stable canonical text serialization for one mixed-precision record.
pub fn MixedPrecisionRecord::to_text(self : MixedPrecisionRecord) -> String {
  let out = StringBuilder()
  out.write_string("MPX1\n")
  let config = self.config
  mixed_write_line(out, "seed", mixed_hex16(config.seed))
  mixed_write_line(out, "model", config.model.label())
  mixed_write_line(out, "kernel", config.model.kernel_label())
  mixed_write_line(out, "precision", config.precision.label())
  mixed_write_line(out, "n_chains", "\{config.n_chains}")
  mixed_write_line(out, "n_steps", "\{config.n_steps}")
  mixed_write_line(out, "burn_in", "\{config.burn_in}")
  mixed_write_line(
    out,
    "proposal_scale",
    mixed_hex16(config.proposal_scale.reinterpret_as_uint64()),
  )
  mixed_write_line(out, "size", "\{config.size}")
  mixed_write_line(
    out,
    "beta",
    mixed_hex16(config.beta.reinterpret_as_uint64()),
  )
  mixed_write_line(
    out,
    "acceptance_scope",
    mixed_acceptance_scope(config.model),
  )
  mixed_write_line(
    out,
    "acceptance_rate",
    mixed_hex16(self.acceptance_rate.reinterpret_as_uint64()),
  )
  mixed_write_line(out, "chain_hash", mixed_hex16(self.chain_hash))
  mixed_write_line(out, "diagnostic_hash", mixed_hex16(self.diagnostic_hash))
  mixed_write_line(
    out,
    "overall_certificate_status",
    self.overall_certificate_status,
  )
  mixed_write_line(
    out,
    "overall_certificate_reason",
    self.overall_certificate_reason,
  )
  mixed_write_line(
    out,
    "underlying_overall_status",
    self.underlying_overall_status,
  )
  mixed_write_line(out, "n_params", "\{self.parameters.length()}")
  for i in 0..<self.parameters.length() {
    let param = self.parameters[i]
    mixed_write_line(
      out,
      "param.\{i}.r_hat",
      mixed_hex16(param.r_hat.reinterpret_as_uint64()),
    )
    mixed_write_line(
      out,
      "param.\{i}.ess",
      mixed_hex16(param.ess.reinterpret_as_uint64()),
    )
    mixed_write_line(
      out,
      "param.\{i}.mcse",
      mixed_hex16(param.mcse.reinterpret_as_uint64()),
    )
    mixed_write_line(
      out,
      "param.\{i}.certificate_status",
      param.certificate_status,
    )
    mixed_write_line(
      out,
      "param.\{i}.certificate_reason",
      param.certificate_reason,
    )
    mixed_write_line(
      out,
      "param.\{i}.underlying_status",
      param.underlying_status,
    )
    mixed_write_line(
      out,
      "param.\{i}.ess_conservative",
      if param.ess_conservative {
        "1"
      } else {
        "0"
      },
    )
    mixed_write_opt_interval(
      out,
      "param.\{i}.r_hat_interval",
      param.r_hat_interval,
    )
    mixed_write_opt_interval(out, "param.\{i}.ess_interval", param.ess_interval)
    mixed_write_opt_interval(
      out,
      "param.\{i}.mcse_interval",
      param.mcse_interval,
    )
    mixed_write_line(
      out,
      "param.\{i}.r_hat_coverage",
      param.r_hat_coverage.label(),
    )
    mixed_write_line(out, "param.\{i}.ess_coverage", param.ess_coverage.label())
    mixed_write_line(
      out,
      "param.\{i}.mcse_coverage",
      param.mcse_coverage.label(),
    )
  }
  out.write_string("END\n")
  out.to_string()
}

///|
pub fn mixed_precision_text_hash(text : String) -> UInt64 {
  let mut hash = 14695981039346656037UL
  for c in text {
    hash = (hash ^ c.to_int().to_uint64()) * 1099511628211UL
  }
  hash
}

///|
/// Deterministic FNV-1a 64-bit fingerprint of the canonical text serialization.
pub fn MixedPrecisionRecord::text_hash(self : MixedPrecisionRecord) -> UInt64 {
  mixed_precision_text_hash(self.to_text())
}

///|
fn mixed_field_value(line : String, key : String) -> String? {
  match line.split_once("=") {
    Some(pair) =>
      if pair.0.to_owned() == key {
        Some(pair.1.to_owned())
      } else {
        None
      }
    None => None
  }
}

///|
fn mixed_field_hex(line : String, key : String) -> UInt64? {
  match mixed_field_value(line, key) {
    Some(text) => mixed_parse_hex_u64(text)
    None => None
  }
}

///|
fn mixed_field_i32(line : String, key : String) -> Int32? {
  match mixed_field_value(line, key) {
    Some(text) => mixed_parse_i32(text)
    None => None
  }
}

///|
priv enum IntervalField {
  IntervalFieldNone
  IntervalFieldSome(@detmath.Interval)
}

///|
fn mixed_field_interval(line : String, key : String) -> IntervalField? {
  match mixed_field_value(line, key) {
    None => None
    Some(text) =>
      if text == "none" {
        Some(IntervalFieldNone)
      } else {
        match text.split_once(":") {
          Some(pair) => {
            let lo_bits = match mixed_parse_hex_u64(pair.0.to_owned()) {
              Some(value) => value
              None => return None
            }
            let hi_bits = match mixed_parse_hex_u64(pair.1.to_owned()) {
              Some(value) => value
              None => return None
            }
            let lo = lo_bits.reinterpret_as_double()
            let hi = hi_bits.reinterpret_as_double()
            if !@detmath.det_is_finite(lo) ||
              !@detmath.det_is_finite(hi) ||
              lo > hi {
              return None
            }
            Some(IntervalFieldSome(@detmath.Interval::new(lo, hi)))
          }
          None => None
        }
      }
  }
}

///|
fn mixed_interval_option(field : IntervalField) -> @detmath.Interval? {
  match field {
    IntervalFieldNone => None
    IntervalFieldSome(interval) => Some(interval)
  }
}

///|
fn mixed_certificate_status_valid(label : String) -> Bool {
  label == "proven" || label == "undecidable" || label == "failed"
}

///|
fn mixed_certificate_reason_valid(label : String) -> Bool {
  let labels = [
    "within_threshold", "within_threshold_conservative_ess", "rhat_above_threshold",
    "ess_below_threshold", "ess_below_threshold_conservative_ess", "rhat_interval_crosses_threshold",
    "ess_interval_crosses_threshold", "ess_interval_crosses_threshold_conservative_ess",
    "insufficient_samples", "non_finite_input", "degenerate_variance", "interval_division_by_zero",
    "interval_domain_error", "interval_non_finite",
  ]
  for value in labels {
    if label == value {
      return true
    }
  }
  false
}

///|
fn mixed_diagnostic_status_valid(label : String) -> Bool {
  let labels = [
    "trusted", "low_ess", "high_rhat", "degenerate_variance", "non_finite", "insufficient_samples",
  ]
  for value in labels {
    if label == value {
      return true
    }
  }
  false
}

///|
pub fn MixedPrecisionRecord::from_text(text : String) -> MixedPrecisionRecord? {
  let trimmed = text.trim()
  if trimmed.is_empty() {
    return None
  }
  let lines = trimmed.split("\n").collect()
  if lines.length() < 20 {
    return None
  }
  if lines[0].to_owned() != "MPX1" ||
    lines[lines.length() - 1].to_owned() != "END" {
    return None
  }
  let seed = match mixed_field_hex(lines[1].to_owned(), "seed") {
    Some(value) => value
    None => return None
  }
  let model_label = match mixed_field_value(lines[2].to_owned(), "model") {
    Some(value) => value
    None => return None
  }
  let model = match mixed_precision_model_from_label(model_label) {
    Some(value) => value
    None => return None
  }
  let kernel_label = match mixed_field_value(lines[3].to_owned(), "kernel") {
    Some(value) => value
    None => return None
  }
  if kernel_label != model.kernel_label() {
    return None
  }
  let precision_label = match
    mixed_field_value(lines[4].to_owned(), "precision") {
    Some(value) => value
    None => return None
  }
  let precision = match precision_mode_from_label(precision_label) {
    Some(value) => value
    None => return None
  }
  let n_chains = match mixed_field_i32(lines[5].to_owned(), "n_chains") {
    Some(value) => value
    None => return None
  }
  let n_steps = match mixed_field_i32(lines[6].to_owned(), "n_steps") {
    Some(value) => value
    None => return None
  }
  let burn_in = match mixed_field_i32(lines[7].to_owned(), "burn_in") {
    Some(value) => value
    None => return None
  }
  let proposal_scale_bits = match
    mixed_field_hex(lines[8].to_owned(), "proposal_scale") {
    Some(value) => value
    None => return None
  }
  let size = match mixed_field_i32(lines[9].to_owned(), "size") {
    Some(value) => value
    None => return None
  }
  let beta_bits = match mixed_field_hex(lines[10].to_owned(), "beta") {
    Some(value) => value
    None => return None
  }
  let acceptance_scope = match
    mixed_field_value(lines[11].to_owned(), "acceptance_scope") {
    Some(value) => value
    None => return None
  }
  if acceptance_scope != mixed_acceptance_scope(model) {
    return None
  }
  let acceptance_rate_bits = match
    mixed_field_hex(lines[12].to_owned(), "acceptance_rate") {
    Some(value) => value
    None => return None
  }
  let acceptance_rate = acceptance_rate_bits.reinterpret_as_double()
  if !@detmath.det_is_finite(acceptance_rate) ||
    acceptance_rate < 0.0 ||
    acceptance_rate > 1.0 {
    return None
  }
  let chain_hash = match mixed_field_hex(lines[13].to_owned(), "chain_hash") {
    Some(value) => value
    None => return None
  }
  let diagnostic_hash = match
    mixed_field_hex(lines[14].to_owned(), "diagnostic_hash") {
    Some(value) => value
    None => return None
  }
  let overall_certificate_status = match
    mixed_field_value(lines[15].to_owned(), "overall_certificate_status") {
    Some(value) => value
    None => return None
  }
  if !mixed_certificate_status_valid(overall_certificate_status) {
    return None
  }
  let overall_certificate_reason = match
    mixed_field_value(lines[16].to_owned(), "overall_certificate_reason") {
    Some(value) => value
    None => return None
  }
  if !mixed_certificate_reason_valid(overall_certificate_reason) {
    return None
  }
  let underlying_overall_status = match
    mixed_field_value(lines[17].to_owned(), "underlying_overall_status") {
    Some(value) => value
    None => return None
  }
  if !mixed_diagnostic_status_valid(underlying_overall_status) {
    return None
  }
  let n_params = match mixed_field_i32(lines[18].to_owned(), "n_params") {
    Some(value) => value
    None => return None
  }
  if n_params <= 0 {
    return None
  }
  let expected = 19 + n_params * 13 + 1
  if lines.length() != expected {
    return None
  }
  let config : MixedPrecisionConfig = {
    seed,
    model,
    precision,
    n_chains,
    n_steps,
    burn_in,
    proposal_scale: proposal_scale_bits.reinterpret_as_double(),
    size,
    beta: beta_bits.reinterpret_as_double(),
  }
  if !mixed_config_valid(config) {
    return None
  }
  match model {
    Gaussian2DMH => if size != 0 || beta_bits != 0UL { return None }
    Ising2DGibbs => if proposal_scale_bits != 0UL { return None }
  }
  let parameters = FixedArray::make(n_params, mixed_empty_parameter_record())
  for i in 0..<n_params {
    let base = 19 + i * 13
    let r_hat_bits = match
      mixed_field_hex(lines[base].to_owned(), "param.\{i}.r_hat") {
      Some(value) => value
      None => return None
    }
    let ess_bits = match
      mixed_field_hex(lines[base + 1].to_owned(), "param.\{i}.ess") {
      Some(value) => value
      None => return None
    }
    let mcse_bits = match
      mixed_field_hex(lines[base + 2].to_owned(), "param.\{i}.mcse") {
      Some(value) => value
      None => return None
    }
    let certificate_status = match
      mixed_field_value(
        lines[base + 3].to_owned(),
        "param.\{i}.certificate_status",
      ) {
      Some(value) => value
      None => return None
    }
    if !mixed_certificate_status_valid(certificate_status) {
      return None
    }
    let certificate_reason = match
      mixed_field_value(
        lines[base + 4].to_owned(),
        "param.\{i}.certificate_reason",
      ) {
      Some(value) => value
      None => return None
    }
    if !mixed_certificate_reason_valid(certificate_reason) {
      return None
    }
    let underlying_status = match
      mixed_field_value(
        lines[base + 5].to_owned(),
        "param.\{i}.underlying_status",
      ) {
      Some(value) => value
      None => return None
    }
    if !mixed_diagnostic_status_valid(underlying_status) {
      return None
    }
    let conservative_value = match
      mixed_field_i32(lines[base + 6].to_owned(), "param.\{i}.ess_conservative") {
      Some(value) => value
      None => return None
    }
    if conservative_value != 0 && conservative_value != 1 {
      return None
    }
    let r_hat_interval_field = match
      mixed_field_interval(
        lines[base + 7].to_owned(),
        "param.\{i}.r_hat_interval",
      ) {
      Some(value) => value
      None => return None
    }
    let ess_interval_field = match
      mixed_field_interval(
        lines[base + 8].to_owned(),
        "param.\{i}.ess_interval",
      ) {
      Some(value) => value
      None => return None
    }
    let mcse_interval_field = match
      mixed_field_interval(
        lines[base + 9].to_owned(),
        "param.\{i}.mcse_interval",
      ) {
      Some(value) => value
      None => return None
    }
    let r_hat_coverage_label = match
      mixed_field_value(
        lines[base + 10].to_owned(),
        "param.\{i}.r_hat_coverage",
      ) {
      Some(value) => value
      None => return None
    }
    let r_hat_coverage = match
      interval_coverage_from_label(r_hat_coverage_label) {
      Some(value) => value
      None => return None
    }
    let ess_coverage_label = match
      mixed_field_value(lines[base + 11].to_owned(), "param.\{i}.ess_coverage") {
      Some(value) => value
      None => return None
    }
    let ess_coverage = match interval_coverage_from_label(ess_coverage_label) {
      Some(value) => value
      None => return None
    }
    let mcse_coverage_label = match
      mixed_field_value(lines[base + 12].to_owned(), "param.\{i}.mcse_coverage") {
      Some(value) => value
      None => return None
    }
    let mcse_coverage = match
      interval_coverage_from_label(mcse_coverage_label) {
      Some(value) => value
      None => return None
    }
    parameters[i] = {
      r_hat: r_hat_bits.reinterpret_as_double(),
      ess: ess_bits.reinterpret_as_double(),
      mcse: mcse_bits.reinterpret_as_double(),
      certificate_status,
      certificate_reason,
      underlying_status,
      ess_conservative: conservative_value == 1,
      r_hat_interval: mixed_interval_option(r_hat_interval_field),
      ess_interval: mixed_interval_option(ess_interval_field),
      mcse_interval: mixed_interval_option(mcse_interval_field),
      r_hat_coverage,
      ess_coverage,
      mcse_coverage,
    }
  }
  Some({
    config,
    acceptance_rate,
    chain_hash,
    diagnostic_hash,
    overall_certificate_status,
    overall_certificate_reason,
    underlying_overall_status,
    parameters,
  })
}

///|
pub fn render_mixed_precision_suite(
  records : Array[MixedPrecisionRecord],
) -> String {
  let out = StringBuilder()
  for i in 0..<records.length() {
    if i > 0 {
      out.write_string("\n")
    }
    out.write_string(records[i].to_text())
  }
  out.to_string()
}

///|
pub fn mixed_precision_suite_text() -> Result[String, @kernel.KernelError] {
  let records = match run_mixed_precision_suite() {
    Ok(value) => value
    Err(error) => return Err(error)
  }
  Ok(render_mixed_precision_suite(records))
}
