///|
/// Minimal sandbox execution interface prototype.
///
/// This package defines configuration, capability declarations, execution
/// requests/results, audit logs, and a replaceable backend abstraction. The
/// included in-process backend is a deterministic sequential fallback that
/// routes to existing sampling and diagnostic APIs. It is an interface
/// prototype, not an operating-system sandbox, Wasm host runtime, or enforced
/// resource-quota implementation.

///|
pub(all) enum SandboxModel {
  Gaussian2DMH
}

///|
pub fn SandboxModel::label(self : SandboxModel) -> String {
  match self {
    Gaussian2DMH => "gaussian_2d_mh"
  }
}

///|
pub fn SandboxModel::dimension(self : SandboxModel) -> Int32 {
  match self {
    Gaussian2DMH => 2
  }
}

///|
fn sandbox_model_from_label(label : String) -> SandboxModel? {
  if label == "gaussian_2d_mh" {
    Some(Gaussian2DMH)
  } else {
    None
  }
}

///|
pub(all) enum SandboxExecutionStatus {
  SandboxExecutionSucceeded
  SandboxExecutionFailed
}

///|
pub fn SandboxExecutionStatus::label(self : SandboxExecutionStatus) -> String {
  match self {
    SandboxExecutionSucceeded => "succeeded"
    SandboxExecutionFailed => "failed"
  }
}

///|
pub(all) enum SandboxError {
  SandboxErrorMissingBackend
  SandboxErrorInvalidRequest
  SandboxErrorInvalidConfiguration
  SandboxErrorDimensionMismatch
  SandboxErrorUnsupportedPrecision
  SandboxErrorKernel(@kernel.KernelError)
}

///|
pub fn SandboxError::label(self : SandboxError) -> String {
  match self {
    SandboxErrorMissingBackend => "missing_backend"
    SandboxErrorInvalidRequest => "invalid_request"
    SandboxErrorInvalidConfiguration => "invalid_configuration"
    SandboxErrorDimensionMismatch => "dimension_mismatch"
    SandboxErrorUnsupportedPrecision => "unsupported_precision"
    SandboxErrorKernel(error) =>
      match error {
        @kernel.KernelErrorInvalidConfiguration =>
          "kernel_invalid_configuration"
        @kernel.KernelErrorDimensionMismatch => "kernel_dimension_mismatch"
        @kernel.KernelErrorNonFiniteTarget => "kernel_non_finite_target"
        @kernel.KernelErrorNonFiniteProposal => "kernel_non_finite_proposal"
        @kernel.KernelErrorInvalidObservation => "kernel_invalid_observation"
        @kernel.KernelErrorInvalidProposalDensity =>
          "kernel_invalid_proposal_density"
      }
  }
}

///|
/// Declared resource quota fields.
///
/// These values are recorded and serialized as part of the request policy.
/// The prototype backend does not enforce them as runtime memory, CPU, time,
/// or allocation limits.
pub struct SandboxQuota {
  priv max_chains : Int32
  priv max_steps : Int32
  priv max_total_samples : Int32
  priv max_output_bytes : Int32
}

///|
pub fn SandboxQuota::new(
  max_chains : Int32,
  max_steps : Int32,
  max_total_samples : Int32,
  max_output_bytes : Int32,
) -> SandboxQuota {
  { max_chains, max_steps, max_total_samples, max_output_bytes, }
}

///|
pub fn SandboxQuota::standard() -> SandboxQuota {
  {
    max_chains: 64,
    max_steps: 100000,
    max_total_samples: 1000000,
    max_output_bytes: 1073741824,
  }
}

///|
pub fn SandboxQuota::max_chains(self : SandboxQuota) -> Int32 {
  self.max_chains
}

///|
pub fn SandboxQuota::max_steps(self : SandboxQuota) -> Int32 {
  self.max_steps
}

///|
pub fn SandboxQuota::max_total_samples(self : SandboxQuota) -> Int32 {
  self.max_total_samples
}

///|
pub fn SandboxQuota::max_output_bytes(self : SandboxQuota) -> Int32 {
  self.max_output_bytes
}

///|
pub fn SandboxQuota::is_valid(self : SandboxQuota) -> Bool {
  self.max_chains > 0 &&
  self.max_steps > 0 &&
  self.max_total_samples > 0 &&
  self.max_output_bytes > 0
}

///|
fn sandbox_is_token(text : String) -> Bool {
  if text.length() == 0 {
    return false
  }
  for c in text {
    let code = c.to_int()
    let valid = (code >= 48 && code <= 57) ||
      (code >= 65 && code <= 90) ||
      (code >= 97 && code <= 122) ||
      code == 95 ||
      code == 45 ||
      code == 46 ||
      code == 58
    if !valid {
      return false
    }
  }
  true
}

///|
fn sandbox_copy_strings(values : Array[String]) -> Array[String] {
  let out : Array[String] = []
  for value in values {
    out.push(value)
  }
  out
}

///|
fn sandbox_sorted_copy(values : Array[String]) -> Array[String] {
  let out = sandbox_copy_strings(values)
  out.sort()
  out
}

///|
/// Declared capability/permission policy.
///
/// Fields are declarative metadata recorded in configuration and audit logs.
/// The prototype backend does not enforce filesystem, network, or module
/// restrictions.
pub struct SandboxCapabilities {
  priv allowed_modules : Array[String]
  priv allowed_operations : Array[String]
  priv allow_filesystem : Bool
  priv allow_network : Bool
}

///|
pub fn SandboxCapabilities::new(
  allowed_modules : Array[String],
  allowed_operations : Array[String],
  allow_filesystem : Bool,
  allow_network : Bool,
) -> SandboxCapabilities {
  {
    allowed_modules: sandbox_sorted_copy(allowed_modules),
    allowed_operations: sandbox_sorted_copy(allowed_operations),
    allow_filesystem,
    allow_network,
  }
}

///|
pub fn SandboxCapabilities::standard() -> SandboxCapabilities {
  SandboxCapabilities::new(
    ["chain", "detmath", "diag", "experiment", "kernel", "rng"],
    ["certify", "diagnose", "sample"],
    false,
    false,
  )
}

///|
pub fn SandboxCapabilities::allowed_modules(
  self : SandboxCapabilities,
) -> Array[String] {
  sandbox_copy_strings(self.allowed_modules)
}

///|
pub fn SandboxCapabilities::allowed_operations(
  self : SandboxCapabilities,
) -> Array[String] {
  sandbox_copy_strings(self.allowed_operations)
}

///|
pub fn SandboxCapabilities::allow_filesystem(
  self : SandboxCapabilities,
) -> Bool {
  self.allow_filesystem
}

///|
pub fn SandboxCapabilities::allow_network(self : SandboxCapabilities) -> Bool {
  self.allow_network
}

///|
pub fn SandboxCapabilities::is_valid(self : SandboxCapabilities) -> Bool {
  for module_name in self.allowed_modules {
    if !sandbox_is_token(module_name) {
      return false
    }
  }
  for operation in self.allowed_operations {
    if !sandbox_is_token(operation) {
      return false
    }
  }
  true
}

///|
pub struct SandboxConfig {
  priv model : SandboxModel
  priv dimension : Int32
  priv precision : @experiment.PrecisionMode
  priv seed : UInt64
  priv n_chains : Int32
  priv n_steps : Int32
  priv burn_in : Int32
  priv quota : SandboxQuota
  priv capabilities : SandboxCapabilities
}

///|
pub fn SandboxConfig::new(
  model : SandboxModel,
  dimension : Int32,
  precision : @experiment.PrecisionMode,
  seed : UInt64,
  n_chains : Int32,
  n_steps : Int32,
  burn_in : Int32,
  quota : SandboxQuota,
  capabilities : SandboxCapabilities,
) -> SandboxConfig {
  {
    model,
    dimension,
    precision,
    seed,
    n_chains,
    n_steps,
    burn_in,
    quota,
    capabilities,
  }
}

///|
/// Standard 2D Gaussian MH request configuration with declared standard
/// quota/capabilities and `PrecisionF64`.
pub fn SandboxConfig::gaussian(
  seed : UInt64,
  n_chains : Int32,
  n_steps : Int32,
  burn_in : Int32,
) -> SandboxConfig {
  SandboxConfig::new(
    Gaussian2DMH,
    2,
    @experiment.PrecisionF64,
    seed,
    n_chains,
    n_steps,
    burn_in,
    SandboxQuota::standard(),
    SandboxCapabilities::standard(),
  )
}

///|
pub fn SandboxConfig::model(self : SandboxConfig) -> SandboxModel {
  self.model
}

///|
pub fn SandboxConfig::dimension(self : SandboxConfig) -> Int32 {
  self.dimension
}

///|
pub fn SandboxConfig::precision(
  self : SandboxConfig,
) -> @experiment.PrecisionMode {
  self.precision
}

///|
pub fn SandboxConfig::seed(self : SandboxConfig) -> UInt64 {
  self.seed
}

///|
pub fn SandboxConfig::n_chains(self : SandboxConfig) -> Int32 {
  self.n_chains
}

///|
pub fn SandboxConfig::n_steps(self : SandboxConfig) -> Int32 {
  self.n_steps
}

///|
pub fn SandboxConfig::burn_in(self : SandboxConfig) -> Int32 {
  self.burn_in
}

///|
pub fn SandboxConfig::quota(self : SandboxConfig) -> SandboxQuota {
  self.quota
}

///|
pub fn SandboxConfig::capabilities(self : SandboxConfig) -> SandboxCapabilities {
  self.capabilities
}

///|
pub fn SandboxConfig::is_valid(self : SandboxConfig) -> Bool {
  self.dimension > 0 &&
  self.n_chains > 0 &&
  self.n_steps > 0 &&
  self.burn_in >= 0 &&
  self.quota.is_valid() &&
  self.capabilities.is_valid()
}

///|
pub fn SandboxConfig::validate(
  self : SandboxConfig,
) -> Result[Unit, SandboxError] {
  if !self.is_valid() {
    return Err(SandboxErrorInvalidConfiguration)
  }
  if self.dimension != self.model.dimension() {
    return Err(SandboxErrorDimensionMismatch)
  }
  Ok(())
}

///|
pub fn SandboxConfig::bitwise_equal(
  self : SandboxConfig,
  other : SandboxConfig,
) -> Bool {
  self.to_text() == other.to_text()
}

///|
pub struct SandboxRequest {
  priv request_id : String
  priv config : SandboxConfig
}

///|
pub fn SandboxRequest::new(
  request_id : String,
  config : SandboxConfig,
) -> SandboxRequest {
  { request_id, config, }
}

///|
pub fn SandboxRequest::request_id(self : SandboxRequest) -> String {
  self.request_id
}

///|
pub fn SandboxRequest::config(self : SandboxRequest) -> SandboxConfig {
  self.config
}

///|
pub fn SandboxRequest::is_valid(self : SandboxRequest) -> Bool {
  sandbox_is_token(self.request_id)
}

///|
pub fn SandboxRequest::config_hash(self : SandboxRequest) -> UInt64 {
  self.config.hash()
}

///|
pub fn SandboxRequest::summary(self : SandboxRequest) -> String {
  let config = self.config
  "\{config.model.label()} dim=\{config.dimension} chains=\{config.n_chains} steps=\{config.n_steps} burn_in=\{config.burn_in} precision=\{config.precision.label()}"
}

///|
pub struct SandboxAuditLog {
  priv request_id : String
  priv backend_name : String
  priv request_summary : String
  priv config_hash : UInt64
  priv status : SandboxExecutionStatus
  priv chain_hash : UInt64?
  priv diagnostic_hash : UInt64?
  priv certificate_hash : UInt64?
  priv certificate_status : String?
  priv error_reason : String?
}

///|
pub fn SandboxAuditLog::request_id(self : SandboxAuditLog) -> String {
  self.request_id
}

///|
pub fn SandboxAuditLog::backend_name(self : SandboxAuditLog) -> String {
  self.backend_name
}

///|
pub fn SandboxAuditLog::request_summary(self : SandboxAuditLog) -> String {
  self.request_summary
}

///|
pub fn SandboxAuditLog::config_hash(self : SandboxAuditLog) -> UInt64 {
  self.config_hash
}

///|
pub fn SandboxAuditLog::status(
  self : SandboxAuditLog,
) -> SandboxExecutionStatus {
  self.status
}

///|
pub fn SandboxAuditLog::chain_hash(self : SandboxAuditLog) -> UInt64? {
  self.chain_hash
}

///|
pub fn SandboxAuditLog::diagnostic_hash(self : SandboxAuditLog) -> UInt64? {
  self.diagnostic_hash
}

///|
pub fn SandboxAuditLog::certificate_hash(self : SandboxAuditLog) -> UInt64? {
  self.certificate_hash
}

///|
pub fn SandboxAuditLog::certificate_status(self : SandboxAuditLog) -> String? {
  self.certificate_status
}

///|
pub fn SandboxAuditLog::error_reason(self : SandboxAuditLog) -> String? {
  self.error_reason
}

///|
pub fn SandboxAuditLog::bitwise_equal(
  self : SandboxAuditLog,
  other : SandboxAuditLog,
) -> Bool {
  self.to_text() == other.to_text()
}

///|
pub struct SandboxFailure {
  priv error : SandboxError
  priv audit : SandboxAuditLog
}

///|
pub fn SandboxFailure::error(self : SandboxFailure) -> SandboxError {
  self.error
}

///|
pub fn SandboxFailure::audit(self : SandboxFailure) -> SandboxAuditLog {
  self.audit
}

///|
fn sandbox_failure(
  request : SandboxRequest,
  backend_name : String,
  error : SandboxError,
) -> SandboxFailure {
  let audit : SandboxAuditLog = {
    request_id: request.request_id(),
    backend_name,
    request_summary: request.summary(),
    config_hash: request.config_hash(),
    status: SandboxExecutionFailed,
    chain_hash: None,
    diagnostic_hash: None,
    certificate_hash: None,
    certificate_status: None,
    error_reason: Some(error.label()),
  }
  { error, audit, }
}

///|
pub struct SandboxResult {
  priv chains : @chain.Chains
  priv report : @diag.DiagnosticReport
  priv certificate : @diag.CertifiedDiagnosticReport
  priv chain_hash : UInt64
  priv diagnostic_hash : UInt64
  priv certificate_hash : UInt64
  priv audit : SandboxAuditLog
}

///|
pub fn SandboxResult::chains(self : SandboxResult) -> @chain.Chains {
  self.chains
}

///|
pub fn SandboxResult::report(self : SandboxResult) -> @diag.DiagnosticReport {
  self.report
}

///|
pub fn SandboxResult::certificate(
  self : SandboxResult,
) -> @diag.CertifiedDiagnosticReport {
  self.certificate
}

///|
pub fn SandboxResult::chain_hash(self : SandboxResult) -> UInt64 {
  self.chain_hash
}

///|
pub fn SandboxResult::diagnostic_hash(self : SandboxResult) -> UInt64 {
  self.diagnostic_hash
}

///|
pub fn SandboxResult::certificate_hash(self : SandboxResult) -> UInt64 {
  self.certificate_hash
}

///|
pub fn SandboxResult::audit(self : SandboxResult) -> SandboxAuditLog {
  self.audit
}

///|
/// Replaceable backend hook. Future Wasm component/host runtimes can provide
/// their own implementation of this open trait.
pub(open) trait SandboxBackend {
  fn backend_name(Self) -> String
  fn execute(Self, SandboxRequest) -> Result[SandboxResult, SandboxFailure]
}
