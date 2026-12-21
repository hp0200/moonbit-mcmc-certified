///|
/// Interval-certified convergence diagnostics and three-state certificates.
///
/// The certificate propagates `@detmath.Interval` enclosures through the same
/// split R-hat, ESS, and MCSE formulas used by `diagnose`. Intervals are
/// outward-rounded engineering interval enclosures, not machine-checked
/// floating-point proofs. The three states classify the enclosure against the
/// existing diagnostic thresholds and are not statistical convergence proofs.

///|
pub(all) enum CertificateStatus {
  Proven
  Undecidable
  Failed
}

///|
pub fn CertificateStatus::label(self : CertificateStatus) -> String {
  match self {
    Proven => "proven"
    Undecidable => "undecidable"
    Failed => "failed"
  }
}

///|
fn certificate_status_severity(self : CertificateStatus) -> Int32 {
  match self {
    Proven => 0
    Undecidable => 1
    Failed => 2
  }
}

///|
pub(all) enum CertificateReason {
  WithinThreshold
  WithinThresholdConservativeEss
  RhatAboveThreshold
  EssBelowThreshold
  EssBelowThresholdConservativeEss
  RhatIntervalCrossesThreshold
  EssIntervalCrossesThreshold
  EssIntervalCrossesThresholdConservativeEss
  InsufficientSamples
  NonFiniteInput
  DegenerateVariance
  IntervalDivisionByZero
  IntervalDomainError
  IntervalNonFinite
}

///|
pub fn CertificateReason::label(self : CertificateReason) -> String {
  match self {
    WithinThreshold => "within_threshold"
    WithinThresholdConservativeEss => "within_threshold_conservative_ess"
    RhatAboveThreshold => "rhat_above_threshold"
    EssBelowThreshold => "ess_below_threshold"
    EssBelowThresholdConservativeEss => "ess_below_threshold_conservative_ess"
    RhatIntervalCrossesThreshold => "rhat_interval_crosses_threshold"
    EssIntervalCrossesThreshold => "ess_interval_crosses_threshold"
    EssIntervalCrossesThresholdConservativeEss =>
      "ess_interval_crosses_threshold_conservative_ess"
    InsufficientSamples => "insufficient_samples"
    NonFiniteInput => "non_finite_input"
    DegenerateVariance => "degenerate_variance"
    IntervalDivisionByZero => "interval_division_by_zero"
    IntervalDomainError => "interval_domain_error"
    IntervalNonFinite => "interval_non_finite"
  }
}

///|
pub struct ParameterCertificate {
  priv r_hat_interval : @detmath.Interval?
  priv mcse_interval : @detmath.Interval?
  priv ess_interval : @detmath.Interval?
  priv ess_conservative : Bool
  priv status : CertificateStatus
  priv reason : CertificateReason
  priv underlying_status : DiagnosticStatus
}

///|
pub fn ParameterCertificate::r_hat_interval(
  self : ParameterCertificate,
) -> @detmath.Interval? {
  self.r_hat_interval
}

///|
pub fn ParameterCertificate::mcse_interval(
  self : ParameterCertificate,
) -> @detmath.Interval? {
  self.mcse_interval
}

///|
pub fn ParameterCertificate::ess_interval(
  self : ParameterCertificate,
) -> @detmath.Interval? {
  self.ess_interval
}

///|
pub fn ParameterCertificate::ess_conservative(
  self : ParameterCertificate,
) -> Bool {
  self.ess_conservative
}

///|
pub fn ParameterCertificate::status(
  self : ParameterCertificate,
) -> CertificateStatus {
  self.status
}

///|
pub fn ParameterCertificate::reason(
  self : ParameterCertificate,
) -> CertificateReason {
  self.reason
}

///|
pub fn ParameterCertificate::underlying_status(
  self : ParameterCertificate,
) -> DiagnosticStatus {
  self.underlying_status
}

///|
pub fn ParameterCertificate::bitwise_equal(
  self : ParameterCertificate,
  other : ParameterCertificate,
) -> Bool {
  certificate_status_severity(self.status) ==
  certificate_status_severity(other.status) &&
  self.reason.label() == other.reason.label() &&
  self.underlying_status.label() == other.underlying_status.label() &&
  self.ess_conservative == other.ess_conservative &&
  certificate_opt_interval_bitwise_equal(
    self.r_hat_interval,
    other.r_hat_interval,
  ) &&
  certificate_opt_interval_bitwise_equal(
    self.mcse_interval,
    other.mcse_interval,
  ) &&
  certificate_opt_interval_bitwise_equal(self.ess_interval, other.ess_interval)
}

///|
pub struct CertifiedDiagnosticReport {
  priv parameters : FixedArray[ParameterCertificate]
  priv overall_status : CertificateStatus
  priv overall_reason : CertificateReason
  priv underlying_status : DiagnosticStatus
  priv n_chains : Int32
  priv n_steps : Int32
  priv n_params : Int32
  priv r_hat_threshold : Double
  priv ess_threshold : Double
}

///|
pub fn CertifiedDiagnosticReport::n_chains(
  self : CertifiedDiagnosticReport,
) -> Int32 {
  self.n_chains
}

///|
pub fn CertifiedDiagnosticReport::n_steps(
  self : CertifiedDiagnosticReport,
) -> Int32 {
  self.n_steps
}

///|
pub fn CertifiedDiagnosticReport::n_params(
  self : CertifiedDiagnosticReport,
) -> Int32 {
  self.n_params
}

///|
pub fn CertifiedDiagnosticReport::r_hat_threshold(
  self : CertifiedDiagnosticReport,
) -> Double {
  self.r_hat_threshold
}

///|
pub fn CertifiedDiagnosticReport::ess_threshold(
  self : CertifiedDiagnosticReport,
) -> Double {
  self.ess_threshold
}

///|
pub fn CertifiedDiagnosticReport::overall_status(
  self : CertifiedDiagnosticReport,
) -> CertificateStatus {
  self.overall_status
}

///|
pub fn CertifiedDiagnosticReport::overall_reason(
  self : CertifiedDiagnosticReport,
) -> CertificateReason {
  self.overall_reason
}

///|
/// Overall status returned by the original heuristic `diagnose`.
pub fn CertifiedDiagnosticReport::underlying_status(
  self : CertifiedDiagnosticReport,
) -> DiagnosticStatus {
  self.underlying_status
}

///|
pub fn CertifiedDiagnosticReport::parameter(
  self : CertifiedDiagnosticReport,
  param : Int32,
) -> ParameterCertificate {
  self.parameters[param]
}

///|
pub fn CertifiedDiagnosticReport::bitwise_equal(
  self : CertifiedDiagnosticReport,
  other : CertifiedDiagnosticReport,
) -> Bool {
  if self.n_chains != other.n_chains ||
    self.n_steps != other.n_steps ||
    self.n_params != other.n_params {
    return false
  }
  if self.r_hat_threshold.reinterpret_as_uint64() !=
    other.r_hat_threshold.reinterpret_as_uint64() ||
    self.ess_threshold.reinterpret_as_uint64() !=
    other.ess_threshold.reinterpret_as_uint64() {
    return false
  }
  if certificate_status_severity(self.overall_status) !=
    certificate_status_severity(other.overall_status) ||
    self.overall_reason.label() != other.overall_reason.label() ||
    self.underlying_status.label() != other.underlying_status.label() {
    return false
  }
  for i in 0..<self.parameters.length() {
    if !self.parameters[i].bitwise_equal(other.parameters[i]) {
      return false
    }
  }
  true
}

///|
/// Canonical binary serialization with magic `CERT`, version 1, raw IEEE-754
/// interval endpoints, and stable integer encodings for states and reasons.
pub fn CertifiedDiagnosticReport::to_bytes(
  self : CertifiedDiagnosticReport,
) -> Bytes {
  let out : Array[Byte] = []
  out.push(b'C')
  out.push(b'E')
  out.push(b'R')
  out.push(b'T')
  out.push(b'\x01')
  certificate_push_u32_le(out, self.n_chains.reinterpret_as_uint())
  certificate_push_u32_le(out, self.n_steps.reinterpret_as_uint())
  certificate_push_u32_le(out, self.n_params.reinterpret_as_uint())
  certificate_push_double(out, self.r_hat_threshold)
  certificate_push_double(out, self.ess_threshold)
  for i in 0..<self.parameters.length() {
    let parameter = self.parameters[i]
    certificate_push_u8(out, certificate_status_code(parameter.status))
    certificate_push_u8(out, certificate_reason_code(parameter.reason))
    certificate_push_u8(
      out,
      certificate_diagnostic_status_code(parameter.underlying_status),
    )
    certificate_push_u8(out, if parameter.ess_conservative { 1 } else { 0 })
    certificate_push_opt_interval(out, parameter.r_hat_interval)
    certificate_push_opt_interval(out, parameter.mcse_interval)
    certificate_push_opt_interval(out, parameter.ess_interval)
  }
  Bytes::from_array(out[:])
}

///|
pub fn CertifiedDiagnosticReport::from_bytes(
  bytes : Bytes,
) -> CertifiedDiagnosticReport? {
  let end = bytes.length()
  if end < 33 {
    return None
  }
  if bytes[0] != b'C' ||
    bytes[1] != b'E' ||
    bytes[2] != b'R' ||
    bytes[3] != b'T' ||
    bytes[4] != b'\x01' {
    return None
  }
  let n_chains_u = certificate_read_u32_le(bytes, 5)
  let n_steps_u = certificate_read_u32_le(bytes, 9)
  let n_params_u = certificate_read_u32_le(bytes, 13)
  if n_chains_u == 0U || n_steps_u == 0U || n_params_u == 0U {
    return None
  }
  if n_chains_u > 2147483647U ||
    n_steps_u > 2147483647U ||
    n_params_u > 2147483647U {
    return None
  }
  let r_hat_threshold = certificate_read_double(bytes, 17)
  let ess_threshold = certificate_read_double(bytes, 25)
  if !@detmath.det_is_finite(r_hat_threshold) ||
    !@detmath.det_is_finite(ess_threshold) {
    return None
  }
  let n_params = n_params_u.reinterpret_as_int()
  let minimum_payload = n_params.to_int64() * 7L
  if minimum_payload > (end - 33).to_int64() {
    return None
  }
  let parameters = FixedArray::make(
    n_params,
    certificate_empty_parameter(DiagnosticTrusted, WithinThreshold),
  )
  let mut pos = 33
  for i in 0..<n_params {
    let status = match
      certificate_status_from_code(bytes[pos].to_uint().reinterpret_as_int()) {
      Some(value) => value
      None => return None
    }
    pos = pos + 1
    let reason = match
      certificate_reason_from_code(bytes[pos].to_uint().reinterpret_as_int()) {
      Some(value) => value
      None => return None
    }
    pos = pos + 1
    let underlying = match
      certificate_diagnostic_status_from_code(
        bytes[pos].to_uint().reinterpret_as_int(),
      ) {
      Some(value) => value
      None => return None
    }
    pos = pos + 1
    let conservative_code = bytes[pos].to_uint().reinterpret_as_int()
    pos = pos + 1
    if conservative_code != 0 && conservative_code != 1 {
      return None
    }
    let r_hat_interval = match certificate_read_opt_interval(bytes, pos, end) {
      Some(pair) => {
        pos = pair.1
        pair.0
      }
      None => return None
    }
    let mcse_interval = match certificate_read_opt_interval(bytes, pos, end) {
      Some(pair) => {
        pos = pair.1
        pair.0
      }
      None => return None
    }
    let ess_interval = match certificate_read_opt_interval(bytes, pos, end) {
      Some(pair) => {
        pos = pair.1
        pair.0
      }
      None => return None
    }
    parameters[i] = {
      r_hat_interval,
      mcse_interval,
      ess_interval,
      ess_conservative: conservative_code == 1,
      status,
      reason,
      underlying_status: underlying,
    }
  }
  if pos != end {
    return None
  }
  Some(
    build_certified_report(
      parameters,
      n_chains_u.reinterpret_as_int(),
      n_steps_u.reinterpret_as_int(),
      n_params,
      r_hat_threshold,
      ess_threshold,
    ),
  )
}

///|
/// Deterministic FNV-1a 64-bit fingerprint of the canonical serialization.
pub fn CertifiedDiagnosticReport::hash(
  self : CertifiedDiagnosticReport,
) -> UInt64 {
  let bytes = self.to_bytes()
  let mut hash = 14695981039346656037UL
  for i in 0..<bytes.length() {
    hash = (hash ^ bytes[i].to_uint64()) * 1099511628211UL
  }
  hash
}

///|
fn certificate_interval_is_finite(interval : @detmath.Interval) -> Bool {
  @detmath.det_is_finite(interval.lo) && @detmath.det_is_finite(interval.hi)
}

///|
fn certificate_interval_bitwise_equal(
  a : @detmath.Interval,
  b : @detmath.Interval,
) -> Bool {
  a.lo.reinterpret_as_uint64() == b.lo.reinterpret_as_uint64() &&
  a.hi.reinterpret_as_uint64() == b.hi.reinterpret_as_uint64()
}

///|
fn certificate_opt_interval_bitwise_equal(
  a : @detmath.Interval?,
  b : @detmath.Interval?,
) -> Bool {
  match a {
    None =>
      match b {
        None => true
        Some(_) => false
      }
    Some(x) =>
      match b {
        None => false
        Some(y) => certificate_interval_bitwise_equal(x, y)
      }
  }
}

///|
fn certificate_status_code(status : CertificateStatus) -> Int32 {
  match status {
    Proven => 1
    Undecidable => 2
    Failed => 3
  }
}

///|
fn certificate_status_from_code(code : Int32) -> CertificateStatus? {
  if code == 1 {
    Some(Proven)
  } else if code == 2 {
    Some(Undecidable)
  } else if code == 3 {
    Some(Failed)
  } else {
    None
  }
}

///|
fn certificate_reason_code(reason : CertificateReason) -> Int32 {
  match reason {
    WithinThreshold => 1
    WithinThresholdConservativeEss => 2
    RhatAboveThreshold => 3
    EssBelowThreshold => 4
    EssBelowThresholdConservativeEss => 5
    RhatIntervalCrossesThreshold => 6
    EssIntervalCrossesThreshold => 7
    EssIntervalCrossesThresholdConservativeEss => 8
    InsufficientSamples => 9
    NonFiniteInput => 10
    DegenerateVariance => 11
    IntervalDivisionByZero => 12
    IntervalDomainError => 13
    IntervalNonFinite => 14
  }
}

///|
fn certificate_reason_from_code(code : Int32) -> CertificateReason? {
  match code {
    1 => Some(WithinThreshold)
    2 => Some(WithinThresholdConservativeEss)
    3 => Some(RhatAboveThreshold)
    4 => Some(EssBelowThreshold)
    5 => Some(EssBelowThresholdConservativeEss)
    6 => Some(RhatIntervalCrossesThreshold)
    7 => Some(EssIntervalCrossesThreshold)
    8 => Some(EssIntervalCrossesThresholdConservativeEss)
    9 => Some(InsufficientSamples)
    10 => Some(NonFiniteInput)
    11 => Some(DegenerateVariance)
    12 => Some(IntervalDivisionByZero)
    13 => Some(IntervalDomainError)
    14 => Some(IntervalNonFinite)
    _ => None
  }
}

///|
fn certificate_diagnostic_status_code(status : DiagnosticStatus) -> Int32 {
  match status {
    DiagnosticTrusted => 1
    DiagnosticLowEss => 2
    DiagnosticHighRhat => 3
    DiagnosticDegenerateVariance => 4
    DiagnosticNonFinite => 5
    DiagnosticInsufficientSamples => 6
  }
}

///|
fn certificate_diagnostic_status_from_code(code : Int32) -> DiagnosticStatus? {
  match code {
    1 => Some(DiagnosticTrusted)
    2 => Some(DiagnosticLowEss)
    3 => Some(DiagnosticHighRhat)
    4 => Some(DiagnosticDegenerateVariance)
    5 => Some(DiagnosticNonFinite)
    6 => Some(DiagnosticInsufficientSamples)
    _ => None
  }
}

///|
fn certificate_push_u8(out : Array[Byte], value : Int32) -> Unit {
  out.push((value & 0xFF).reinterpret_as_uint().to_byte())
}

///|
fn certificate_push_u32_le(out : Array[Byte], value : UInt32) -> Unit {
  for i in 0..<4 {
    out.push(((value >> (8 * i)) & 0xFFU).to_byte())
  }
}

///|
fn certificate_push_u64_le(out : Array[Byte], value : UInt64) -> Unit {
  for i in 0..<8 {
    out.push(((value >> (8 * i)) & 0xFFUL).to_byte())
  }
}

///|
fn certificate_push_double(out : Array[Byte], value : Double) -> Unit {
  certificate_push_u64_le(out, value.reinterpret_as_uint64())
}

///|
fn certificate_push_opt_interval(
  out : Array[Byte],
  value : @detmath.Interval?,
) -> Unit {
  match value {
    None => certificate_push_u8(out, 0)
    Some(interval) => {
      certificate_push_u8(out, 1)
      certificate_push_double(out, interval.lo)
      certificate_push_double(out, interval.hi)
    }
  }
}

///|
fn certificate_read_u32_le(bytes : Bytes, offset : Int32) -> UInt32 {
  let mut value = 0U
  for i in 0..<4 {
    value = value | (bytes[offset + i].to_uint() << (8 * i))
  }
  value
}

///|
fn certificate_read_u64_le(bytes : Bytes, offset : Int32) -> UInt64 {
  let mut value = 0UL
  for i in 0..<8 {
    value = value | (bytes[offset + i].to_uint64() << (8 * i))
  }
  value
}

///|
fn certificate_read_double(bytes : Bytes, offset : Int32) -> Double {
  certificate_read_u64_le(bytes, offset).reinterpret_as_double()
}

///|
fn certificate_read_opt_interval(
  bytes : Bytes,
  offset : Int32,
  end : Int32,
) -> (@detmath.Interval?, Int32)? {
  if offset >= end {
    return None
  }
  let flag = bytes[offset].to_uint().reinterpret_as_int()
  if flag == 0 {
    return Some((None, offset + 1))
  }
  if flag != 1 {
    return None
  }
  if offset + 17 > end {
    return None
  }
  let lo = certificate_read_double(bytes, offset + 1)
  let hi = certificate_read_double(bytes, offset + 9)
  if !@detmath.det_is_finite(lo) || !@detmath.det_is_finite(hi) || lo > hi {
    return None
  }
  Some((Some(@detmath.Interval::new(lo, hi)), offset + 17))
}

///|
fn certificate_empty_parameter(
  underlying : DiagnosticStatus,
  reason : CertificateReason,
) -> ParameterCertificate {
  {
    r_hat_interval: None,
    mcse_interval: None,
    ess_interval: None,
    ess_conservative: false,
    status: Failed,
    reason,
    underlying_status: underlying,
  }
}

///|
fn certificate_make_parameter(
  r_hat_interval : @detmath.Interval?,
  mcse_interval : @detmath.Interval?,
  ess_interval : @detmath.Interval?,
  ess_conservative : Bool,
  status : CertificateStatus,
  reason : CertificateReason,
  underlying_status : DiagnosticStatus,
) -> ParameterCertificate {
  {
    r_hat_interval,
    mcse_interval,
    ess_interval,
    ess_conservative,
    status,
    reason,
    underlying_status,
  }
}

///|
fn certificate_interval_error_reason(
  error : @detmath.IntervalError,
) -> CertificateReason {
  match error {
    @detmath.IntervalErrorDivisionByZero => IntervalDivisionByZero
    @detmath.IntervalErrorDomain => IntervalDomainError
  }
}

///|
priv struct RhatIntervalData {
  r_hat : @detmath.Interval
  var_hat : @detmath.Interval
}

///|
/// Mirror `split_rhat` with interval arithmetic. Input doubles are exact point
/// intervals; outward rounding encloses the deterministic computation.
fn split_rhat_interval(
  chains : @chain.Chains,
  param : Int32,
  half : Int32,
) -> Result[RhatIntervalData, CertificateReason] {
  let n_chains = chains.n_chains()
  let m = n_chains * 2
  let means = FixedArray::make(m, @detmath.Interval::point(0.0))
  let variances = FixedArray::make(m, @detmath.Interval::point(0.0))
  let half_double = half.to_double()
  for chain in 0..<n_chains {
    for part in 0..<2 {
      let start = part * half
      let mut sum = @detmath.Interval::point(0.0)
      for t in 0..<half {
        let value = chains.get(chain, start + t, param)
        if !@detmath.det_is_finite(value) {
          return Err(NonFiniteInput)
        }
        sum = sum.add(@detmath.Interval::point(value))
      }
      let mean = match sum.div(@detmath.Interval::point(half_double)) {
        Ok(value) => value
        Err(error) => return Err(certificate_interval_error_reason(error))
      }
      if !certificate_interval_is_finite(mean) {
        return Err(IntervalNonFinite)
      }
      let mut sum_sq = @detmath.Interval::point(0.0)
      for t in 0..<half {
        let value = chains.get(chain, start + t, param)
        let delta = @detmath.Interval::point(value).sub(mean)
        sum_sq = sum_sq.add(delta.mul(delta))
      }
      let variance = match
        sum_sq.div(@detmath.Interval::point((half - 1).to_double())) {
        Ok(value) => value
        Err(error) => return Err(certificate_interval_error_reason(error))
      }
      if !certificate_interval_is_finite(variance) {
        return Err(IntervalNonFinite)
      }
      let index = chain * 2 + part
      means[index] = mean
      variances[index] = variance
    }
  }
  let mut grand_mean = @detmath.Interval::point(0.0)
  for i in 0..<m {
    grand_mean = grand_mean.add(means[i])
  }
  grand_mean = match grand_mean.div(@detmath.Interval::point(m.to_double())) {
    Ok(value) => value
    Err(error) => return Err(certificate_interval_error_reason(error))
  }
  if !certificate_interval_is_finite(grand_mean) {
    return Err(IntervalNonFinite)
  }
  let mut between_sum = @detmath.Interval::point(0.0)
  for i in 0..<m {
    let delta = means[i].sub(grand_mean)
    between_sum = between_sum.add(delta.mul(delta))
  }
  let between_factor = match
    @detmath.Interval::point(half.to_double()).div(
      @detmath.Interval::point((m - 1).to_double()),
    ) {
    Ok(value) => value
    Err(error) => return Err(certificate_interval_error_reason(error))
  }
  let between = between_sum.mul(between_factor)
  let mut within_sum = @detmath.Interval::point(0.0)
  for i in 0..<m {
    within_sum = within_sum.add(variances[i])
  }
  let within = match within_sum.div(@detmath.Interval::point(m.to_double())) {
    Ok(value) => value
    Err(error) => return Err(certificate_interval_error_reason(error))
  }
  if !certificate_interval_is_finite(between) ||
    !certificate_interval_is_finite(within) {
    return Err(IntervalNonFinite)
  }
  if within.lo <= 0.0 {
    return Err(DegenerateVariance)
  }
  let within_factor = match
    @detmath.Interval::point((half - 1).to_double()).div(
      @detmath.Interval::point(half.to_double()),
    ) {
    Ok(value) => value
    Err(error) => return Err(certificate_interval_error_reason(error))
  }
  let between_scaled = match
    between.div(@detmath.Interval::point(half.to_double())) {
    Ok(value) => value
    Err(error) => return Err(certificate_interval_error_reason(error))
  }
  let var_hat = within_factor.mul(within).add(between_scaled)
  if !certificate_interval_is_finite(var_hat) {
    return Err(IntervalNonFinite)
  }
  let ratio = match var_hat.div(within) {
    Ok(value) => value
    Err(error) => return Err(certificate_interval_error_reason(error))
  }
  if !certificate_interval_is_finite(ratio) {
    return Err(IntervalNonFinite)
  }
  let r_hat = match @detmath.Interval::sqrt(ratio) {
    Ok(value) => value
    Err(@detmath.IntervalErrorDomain) => return Err(IntervalDomainError)
    Err(_) => return Err(IntervalDivisionByZero)
  }
  if !certificate_interval_is_finite(r_hat) {
    return Err(IntervalNonFinite)
  }
  Ok({ r_hat, var_hat, })
}

///|
priv struct EssIntervalData {
  interval : @detmath.Interval
  conservative : Bool
}

///|
priv struct EssChainStats {
  means : FixedArray[@detmath.Interval]
  gamma0 : FixedArray[@detmath.Interval]
}

///|
fn pooled_autocorrelation_interval(
  chains : @chain.Chains,
  param : Int32,
  means : FixedArray[@detmath.Interval],
  gamma0 : FixedArray[@detmath.Interval],
  lag : Int32,
) -> Result[@detmath.Interval, CertificateReason] {
  let n_chains = chains.n_chains()
  let n_steps = chains.n_steps()
  let denominator = @detmath.Interval::point((n_steps - lag).to_double())
  let mut total = @detmath.Interval::point(0.0)
  for chain in 0..<n_chains {
    let base = gamma0[chain]
    if !certificate_interval_is_finite(base) {
      return Err(IntervalNonFinite)
    }
    let contribution = if base.hi <= 0.0 {
      if lag == 0 {
        @detmath.Interval::point(1.0)
      } else {
        @detmath.Interval::point(0.0)
      }
    } else if base.lo <= 0.0 {
      return Err(IntervalDivisionByZero)
    } else {
      let mean = means[chain]
      let mut covariance = @detmath.Interval::point(0.0)
      for t in 0..<(n_steps - lag) {
        let a = @detmath.Interval::point(chains.get(chain, t, param)).sub(mean)
        let b = @detmath.Interval::point(chains.get(chain, t + lag, param)).sub(
          mean,
        )
        covariance = covariance.add(a.mul(b))
      }
      let covariance_mean = match covariance.div(denominator) {
        Ok(value) => value
        Err(error) => return Err(certificate_interval_error_reason(error))
      }
      if !certificate_interval_is_finite(covariance_mean) {
        return Err(IntervalNonFinite)
      }
      match covariance_mean.div(base) {
        Ok(value) => value
        Err(error) => return Err(certificate_interval_error_reason(error))
      }
    }
    total = total.add(contribution)
  }
  let result = match total.div(@detmath.Interval::point(n_chains.to_double())) {
    Ok(value) => value
    Err(error) => return Err(certificate_interval_error_reason(error))
  }
  if !certificate_interval_is_finite(result) {
    return Err(IntervalNonFinite)
  }
  Ok(result)
}

///|
fn chain_means_and_gamma0_interval(
  chains : @chain.Chains,
  param : Int32,
  n_steps : Int32,
) -> Result[EssChainStats, CertificateReason] {
  let n_chains = chains.n_chains()
  let means = FixedArray::make(n_chains, @detmath.Interval::point(0.0))
  let gamma0 = FixedArray::make(n_chains, @detmath.Interval::point(0.0))
  let n_double = n_steps.to_double()
  for chain in 0..<n_chains {
    let mut sum = @detmath.Interval::point(0.0)
    for t in 0..<n_steps {
      let value = chains.get(chain, t, param)
      if !@detmath.det_is_finite(value) {
        return Err(NonFiniteInput)
      }
      sum = sum.add(@detmath.Interval::point(value))
    }
    let mean = match sum.div(@detmath.Interval::point(n_double)) {
      Ok(value) => value
      Err(error) => return Err(certificate_interval_error_reason(error))
    }
    if !certificate_interval_is_finite(mean) {
      return Err(IntervalNonFinite)
    }
    let mut sum_sq = @detmath.Interval::point(0.0)
    for t in 0..<n_steps {
      let delta = @detmath.Interval::point(chains.get(chain, t, param)).sub(
        mean,
      )
      sum_sq = sum_sq.add(delta.mul(delta))
    }
    let variance = match sum_sq.div(@detmath.Interval::point(n_double)) {
      Ok(value) => value
      Err(error) => return Err(certificate_interval_error_reason(error))
    }
    if !certificate_interval_is_finite(variance) {
      return Err(IntervalNonFinite)
    }
    means[chain] = mean
    gamma0[chain] = variance
  }
  Ok({ means, gamma0, })
}

///|
fn ess_pair_interval(
  chains : @chain.Chains,
  param : Int32,
  means : FixedArray[@detmath.Interval],
  gamma0 : FixedArray[@detmath.Interval],
  pair_index : Int32,
) -> Result[@detmath.Interval, CertificateReason] {
  let n_steps = chains.n_steps()
  let even_lag = pair_index * 2
  let rho_even = match
    pooled_autocorrelation_interval(chains, param, means, gamma0, even_lag) {
    Ok(value) => value
    Err(reason) => return Err(reason)
  }
  let odd_lag = even_lag + 1
  let rho_odd = if odd_lag < n_steps {
    match
      pooled_autocorrelation_interval(chains, param, means, gamma0, odd_lag) {
      Ok(value) => value
      Err(reason) => return Err(reason)
    }
  } else {
    @detmath.Interval::point(0.0)
  }
  let pair = rho_even.add(rho_odd)
  if !certificate_interval_is_finite(pair) {
    return Err(IntervalNonFinite)
  }
  Ok(pair)
}

///|
/// Conservative Geyer bounds used when an interval pair straddles zero and the
/// truncation point is ambiguous. The returned interval encloses ESS for every
/// consistent truncation depth; `conservative` is true.
fn ess_conservative_interval(
  chains : @chain.Chains,
  param : Int32,
  n_steps : Int32,
  means : FixedArray[@detmath.Interval],
  gamma0 : FixedArray[@detmath.Interval],
) -> Result[EssIntervalData, CertificateReason] {
  let mut pair_sum_lower = @detmath.Interval::point(0.0)
  let mut pair_sum_positive_upper = @detmath.Interval::point(0.0)
  let mut prefix_positive = true
  let mut pair_index = 0
  while pair_index * 2 < n_steps {
    let pair = match
      ess_pair_interval(chains, param, means, gamma0, pair_index) {
      Ok(value) => value
      Err(reason) => return Err(reason)
    }
    if prefix_positive {
      if pair.lo > 0.0 {
        pair_sum_lower = pair_sum_lower.add(@detmath.Interval::point(pair.lo))
      } else {
        prefix_positive = false
      }
    }
    let positive_upper = if pair.hi > 0.0 { pair.hi } else { 0.0 }
    pair_sum_positive_upper = pair_sum_positive_upper.add(
      @detmath.Interval::point(positive_upper),
    )
    pair_index = pair_index + 1
  }
  let tau_lower_raw = @detmath.Interval::point(-1.0).add(
    pair_sum_lower.mul(@detmath.Interval::point(2.0)),
  )
  let tau_upper_raw = @detmath.Interval::point(-1.0).add(
    pair_sum_positive_upper.mul(@detmath.Interval::point(2.0)),
  )
  let mut tau_lower = if tau_lower_raw.lo > 1.0 {
    tau_lower_raw.lo
  } else {
    1.0
  }
  let mut tau_upper = if tau_upper_raw.hi > 1.0 {
    tau_upper_raw.hi
  } else {
    1.0
  }
  if !@detmath.det_is_finite(tau_lower) || !@detmath.det_is_finite(tau_upper) {
    return Err(IntervalNonFinite)
  }
  if tau_upper < tau_lower {
    let swap = tau_lower
    tau_lower = tau_upper
    tau_upper = swap
  }
  let tau_interval = @detmath.Interval::new(tau_lower, tau_upper)
  let ess = match
    @detmath.Interval::point((chains.n_chains() * n_steps).to_double()).div(
      tau_interval,
    ) {
    Ok(value) => value
    Err(error) => return Err(certificate_interval_error_reason(error))
  }
  if !certificate_interval_is_finite(ess) {
    return Err(IntervalNonFinite)
  }
  Ok({ interval: ess, conservative: true, })
}

///|
fn compute_ess_interval(
  chains : @chain.Chains,
  param : Int32,
) -> Result[EssIntervalData, CertificateReason] {
  let n_steps = chains.n_steps()
  let stats = match chain_means_and_gamma0_interval(chains, param, n_steps) {
    Ok(value) => value
    Err(reason) => return Err(reason)
  }
  let mut total_gamma0 = @detmath.Interval::point(0.0)
  for i in 0..<stats.gamma0.length() {
    total_gamma0 = total_gamma0.add(stats.gamma0[i])
  }
  if total_gamma0.hi <= 0.0 {
    return Err(IntervalDivisionByZero)
  }
  let mut pair_sum = @detmath.Interval::point(0.0)
  let mut pair_index = 0
  while pair_index * 2 < n_steps {
    let pair = match
      ess_pair_interval(chains, param, stats.means, stats.gamma0, pair_index) {
      Ok(value) => value
      Err(reason) => return Err(reason)
    }
    if pair.hi <= 0.0 {
      break
    }
    if pair.lo <= 0.0 {
      return ess_conservative_interval(
        chains,
        param,
        n_steps,
        stats.means,
        stats.gamma0,
      )
    }
    pair_sum = pair_sum.add(pair)
    pair_index = pair_index + 1
  }
  let tau_raw = @detmath.Interval::point(-1.0).add(
    pair_sum.mul(@detmath.Interval::point(2.0)),
  )
  let tau_lower = if tau_raw.lo > 1.0 { tau_raw.lo } else { 1.0 }
  let tau_upper = if tau_raw.hi > 1.0 { tau_raw.hi } else { 1.0 }
  if !@detmath.det_is_finite(tau_lower) || !@detmath.det_is_finite(tau_upper) {
    return Err(IntervalNonFinite)
  }
  let tau_interval = @detmath.Interval::new(tau_lower, tau_upper)
  let ess = match
    @detmath.Interval::point((chains.n_chains() * n_steps).to_double()).div(
      tau_interval,
    ) {
    Ok(value) => value
    Err(error) => return Err(certificate_interval_error_reason(error))
  }
  if !certificate_interval_is_finite(ess) {
    return Err(IntervalNonFinite)
  }
  Ok({ interval: ess, conservative: false, })
}

///|
priv struct EssMcseComputation {
  ess : @detmath.Interval?
  mcse : @detmath.Interval?
  ess_conservative : Bool
  error : CertificateReason?
}

///|
fn compute_ess_mcse_interval(
  chains : @chain.Chains,
  param : Int32,
  var_hat : @detmath.Interval,
) -> EssMcseComputation {
  let ess_data = match compute_ess_interval(chains, param) {
    Ok(value) => value
    Err(reason) =>
      return {
        ess: None,
        mcse: None,
        ess_conservative: false,
        error: Some(reason),
      }
  }
  let ratio = match var_hat.div(ess_data.interval) {
    Ok(value) => value
    Err(error) =>
      return {
        ess: Some(ess_data.interval),
        mcse: None,
        ess_conservative: ess_data.conservative,
        error: Some(certificate_interval_error_reason(error)),
      }
  }
  if !certificate_interval_is_finite(ratio) {
    return {
      ess: Some(ess_data.interval),
      mcse: None,
      ess_conservative: ess_data.conservative,
      error: Some(IntervalNonFinite),
    }
  }
  let mcse = match @detmath.Interval::sqrt(ratio) {
    Ok(value) => value
    Err(@detmath.IntervalErrorDomain) =>
      return {
        ess: Some(ess_data.interval),
        mcse: None,
        ess_conservative: ess_data.conservative,
        error: Some(IntervalDomainError),
      }
    Err(_) =>
      return {
        ess: Some(ess_data.interval),
        mcse: None,
        ess_conservative: ess_data.conservative,
        error: Some(IntervalDivisionByZero),
      }
  }
  if !certificate_interval_is_finite(mcse) {
    return {
      ess: Some(ess_data.interval),
      mcse: None,
      ess_conservative: ess_data.conservative,
      error: Some(IntervalNonFinite),
    }
  }
  {
    ess: Some(ess_data.interval),
    mcse: Some(mcse),
    ess_conservative: ess_data.conservative,
    error: None,
  }
}

///|
/// Pure classification of completed interval enclosures against the diagnostic
/// thresholds. This is the single decision boundary used by the certificate.
fn classify_certificate_intervals(
  r_hat : @detmath.Interval,
  ess : @detmath.Interval,
  ess_conservative : Bool,
  r_hat_threshold : Double,
  ess_threshold : Double,
) -> (CertificateStatus, CertificateReason) {
  if r_hat.lo > r_hat_threshold {
    return (Failed, RhatAboveThreshold)
  }
  if r_hat.hi > r_hat_threshold {
    return (Undecidable, RhatIntervalCrossesThreshold)
  }
  if ess.hi < ess_threshold {
    if ess_conservative {
      return (Failed, EssBelowThresholdConservativeEss)
    }
    return (Failed, EssBelowThreshold)
  }
  if ess.lo < ess_threshold {
    if ess_conservative {
      return (Undecidable, EssIntervalCrossesThresholdConservativeEss)
    }
    return (Undecidable, EssIntervalCrossesThreshold)
  }
  if ess_conservative {
    return (Proven, WithinThresholdConservativeEss)
  }
  (Proven, WithinThreshold)
}

///|
fn certify_parameter(
  chains : @chain.Chains,
  param : Int32,
  half : Int32,
  r_hat_threshold : Double,
  ess_threshold : Double,
  underlying : DiagnosticStatus,
) -> ParameterCertificate {
  let n_chains = chains.n_chains()
  let n_steps = chains.n_steps()
  for chain in 0..<n_chains {
    for t in 0..<n_steps {
      if !@detmath.det_is_finite(chains.get(chain, t, param)) {
        return certificate_make_parameter(
          None,
          None,
          None,
          false,
          Failed,
          NonFiniteInput,
          underlying,
        )
      }
    }
  }
  let rhat_data = match split_rhat_interval(chains, param, half) {
    Ok(value) => value
    Err(DegenerateVariance) =>
      return certificate_make_parameter(
        None,
        None,
        None,
        false,
        Failed,
        DegenerateVariance,
        underlying,
      )
    Err(NonFiniteInput) =>
      return certificate_make_parameter(
        None,
        None,
        None,
        false,
        Failed,
        NonFiniteInput,
        underlying,
      )
    Err(IntervalDivisionByZero) =>
      return certificate_make_parameter(
        None,
        None,
        None,
        false,
        Undecidable,
        IntervalDivisionByZero,
        underlying,
      )
    Err(IntervalDomainError) =>
      return certificate_make_parameter(
        None,
        None,
        None,
        false,
        Undecidable,
        IntervalDomainError,
        underlying,
      )
    Err(_) =>
      return certificate_make_parameter(
        None,
        None,
        None,
        false,
        Undecidable,
        IntervalNonFinite,
        underlying,
      )
  }
  let ess_mcse = compute_ess_mcse_interval(chains, param, rhat_data.var_hat)
  if rhat_data.r_hat.lo > r_hat_threshold {
    return certificate_make_parameter(
      Some(rhat_data.r_hat),
      ess_mcse.mcse,
      ess_mcse.ess,
      ess_mcse.ess_conservative,
      Failed,
      RhatAboveThreshold,
      underlying,
    )
  }
  if rhat_data.r_hat.hi > r_hat_threshold {
    return certificate_make_parameter(
      Some(rhat_data.r_hat),
      ess_mcse.mcse,
      ess_mcse.ess,
      ess_mcse.ess_conservative,
      Undecidable,
      RhatIntervalCrossesThreshold,
      underlying,
    )
  }
  match ess_mcse.error {
    Some(reason) =>
      return certificate_make_parameter(
        Some(rhat_data.r_hat),
        ess_mcse.mcse,
        ess_mcse.ess,
        ess_mcse.ess_conservative,
        Undecidable,
        reason,
        underlying,
      )
    None => ()
  }
  match (ess_mcse.ess, ess_mcse.mcse) {
    (Some(ess_interval), Some(mcse_interval)) => {
      let (status, reason) = classify_certificate_intervals(
        rhat_data.r_hat,
        ess_interval,
        ess_mcse.ess_conservative,
        r_hat_threshold,
        ess_threshold,
      )
      certificate_make_parameter(
        Some(rhat_data.r_hat),
        Some(mcse_interval),
        Some(ess_interval),
        ess_mcse.ess_conservative,
        status,
        reason,
        underlying,
      )
    }
    (Some(ess_interval), None) =>
      certificate_make_parameter(
        Some(rhat_data.r_hat),
        None,
        Some(ess_interval),
        ess_mcse.ess_conservative,
        Undecidable,
        IntervalDomainError,
        underlying,
      )
    (None, _) =>
      certificate_make_parameter(
        Some(rhat_data.r_hat),
        None,
        None,
        ess_mcse.ess_conservative,
        Undecidable,
        IntervalNonFinite,
        underlying,
      )
  }
}

///|
fn build_certified_report(
  parameters : FixedArray[ParameterCertificate],
  n_chains : Int32,
  n_steps : Int32,
  n_params : Int32,
  r_hat_threshold : Double,
  ess_threshold : Double,
) -> CertifiedDiagnosticReport {
  let first = parameters[0]
  let mut overall_status = first.status
  let mut overall_reason = first.reason
  let mut underlying_status = first.underlying_status
  for i in 1..<parameters.length() {
    let parameter = parameters[i]
    if certificate_status_severity(parameter.status) >
      certificate_status_severity(overall_status) {
      overall_status = parameter.status
      overall_reason = parameter.reason
    }
    underlying_status = worse_status(
      underlying_status,
      parameter.underlying_status,
    )
  }
  {
    parameters,
    overall_status,
    overall_reason,
    underlying_status,
    n_chains,
    n_steps,
    n_params,
    r_hat_threshold,
    ess_threshold,
  }
}

///|
/// Compute interval-certified diagnostics while leaving `diagnose` untouched.
///
/// The certificate predicate follows the existing heuristic trust rule:
/// split R-hat <= `1.01` and ESS >= `400.0`. Proven requires the upper R-hat
/// bound to satisfy the threshold and the lower ESS bound to satisfy its
/// threshold. Failed covers refuted predicates and invalid/degenerate inputs.
/// Undecidable covers intervals crossing a threshold and unavailable
/// enclosures. MCSE bounds are reported but have no pass/fail threshold.
pub fn diagnose_certified(chains : @chain.Chains) -> CertifiedDiagnosticReport {
  let baseline = diagnose(chains)
  let n_chains = chains.n_chains()
  let n_steps = chains.n_steps()
  let n_params = chains.n_params()
  let insufficient = n_chains < 2 || n_steps < 4
  let half = n_steps / 2
  let parameters = FixedArray::make(
    n_params,
    certificate_empty_parameter(DiagnosticTrusted, WithinThreshold),
  )
  for param in 0..<n_params {
    let underlying = baseline.status(param)
    let certificate = if insufficient {
      certificate_make_parameter(
        None,
        None,
        None,
        false,
        Failed,
        InsufficientSamples,
        underlying,
      )
    } else {
      certify_parameter(
        chains,
        param,
        half,
        R_HAT_TRUST_THRESHOLD,
        ESS_TRUST_THRESHOLD,
        underlying,
      )
    }
    parameters[param] = certificate
  }
  build_certified_report(
    parameters,
    n_chains,
    n_steps,
    n_params,
    R_HAT_TRUST_THRESHOLD,
    ESS_TRUST_THRESHOLD,
  )
}
