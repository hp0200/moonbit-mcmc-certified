///|
/// Deterministic in-process sequential fallback backend.
///
/// This backend validates the request and routes supported Gaussian 2D MH
/// requests directly to `experiment.run_gaussian_mh`, then computes the
/// certified diagnostic report from the resulting chains. It does not spawn a
/// Wasm runtime, enforce quotas, or enforce declared capability restrictions.

///|
pub struct InProcessBackend {
  priv label : String
}

///|
pub fn InProcessBackend::new() -> InProcessBackend {
  { label: "in-process-sequential", }
}

///|
pub fn InProcessBackend::label(self : InProcessBackend) -> String {
  self.label
}

///|
pub impl SandboxBackend for InProcessBackend with fn backend_name(self) {
  self.label
}

///|
pub impl SandboxBackend for InProcessBackend with fn execute(self, request) {
  let backend_name = self.label
  if !request.is_valid() {
    return Err(
      sandbox_failure(request, backend_name, SandboxErrorInvalidRequest),
    )
  }
  match request.config().validate() {
    Err(error) => return Err(sandbox_failure(request, backend_name, error))
    Ok(_) => ()
  }
  let config = request.config()
  if config.precision().label() != "f64" {
    return Err(
      sandbox_failure(request, backend_name, SandboxErrorUnsupportedPrecision),
    )
  }
  match
    @experiment.run_gaussian_mh(
      config.seed(),
      config.n_chains(),
      config.n_steps(),
      config.burn_in(),
    ) {
    Err(error) =>
      Err(sandbox_failure(request, backend_name, SandboxErrorKernel(error)))
    Ok(experiment_result) => {
      let chains = experiment_result.chains()
      let certificate = @diag.diagnose_certified(chains)
      let chain_hash = experiment_result.chain_hash()
      let diagnostic_hash = experiment_result.diagnostic_hash()
      let certificate_hash = certificate.hash()
      let audit : SandboxAuditLog = {
        request_id: request.request_id(),
        backend_name,
        request_summary: request.summary(),
        config_hash: request.config_hash(),
        status: SandboxExecutionSucceeded,
        chain_hash: Some(chain_hash),
        diagnostic_hash: Some(diagnostic_hash),
        certificate_hash: Some(certificate_hash),
        certificate_status: Some(certificate.overall_status().label()),
        error_reason: None,
      }
      let result : SandboxResult = {
        chains,
        report: experiment_result.report(),
        certificate,
        chain_hash,
        diagnostic_hash,
        certificate_hash,
        audit,
      }
      Ok(result)
    }
  }
}

///|
/// Execute a request through an optional backend. A missing backend is an
/// explicit `SandboxErrorMissingBackend` failure with an audit log record.
pub fn[B : SandboxBackend] execute_sandbox(
  backend : B?,
  request : SandboxRequest,
) -> Result[SandboxResult, SandboxFailure] {
  match backend {
    Some(value) => value.execute(request)
    None => Err(sandbox_failure(request, "missing", SandboxErrorMissingBackend))
  }
}
