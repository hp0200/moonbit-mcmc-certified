///|
fn sandbox_expect_failure(
  result : Result[@sandbox.SandboxResult, @sandbox.SandboxFailure],
) -> @sandbox.SandboxFailure raise {
  match result {
    Ok(_) => fail("sandbox execution must fail")
    Err(failure) => failure
  }
}

///|
/// Custom backend wrapper used to exercise the replaceable backend hook.
struct WrappedSandboxBackend {
  inner : @sandbox.InProcessBackend
  calls : FixedArray[Int32]
}

///|
impl @sandbox.SandboxBackend for WrappedSandboxBackend with fn backend_name(
  _self,
) {
  "wrapped-backend"
}

///|
impl @sandbox.SandboxBackend for WrappedSandboxBackend with fn execute(
  self,
  request,
) {
  self.calls[0] = self.calls[0] + 1
  @sandbox.execute_sandbox(Some(self.inner), request)
}

///|
test "sandbox execution matches direct gaussian experiment bit-exactly" {
  let config = @sandbox.SandboxConfig::gaussian(2024UL, 4, 250, 50)
  let request = @sandbox.SandboxRequest::new("req-parity", config)
  let backend = @sandbox.InProcessBackend::new()
  let sandboxed = match @sandbox.execute_sandbox(Some(backend), request) {
    Ok(value) => value
    Err(_) => fail("sandbox execution must succeed")
  }
  let direct = match @experiment.run_gaussian_mh(2024UL, 4, 250, 50) {
    Ok(value) => value
    Err(_) => fail("direct experiment must succeed")
  }
  let direct_certificate = @diag.diagnose_certified(direct.chains())
  assert_true(sandboxed.chains().bitwise_equal(direct.chains()))
  assert_true(sandboxed.report().bitwise_equal(direct.report()))
  assert_true(sandboxed.certificate().bitwise_equal(direct_certificate))
  assert_eq(sandboxed.chain_hash(), direct.chain_hash())
  assert_eq(sandboxed.diagnostic_hash(), direct.diagnostic_hash())
  assert_eq(sandboxed.certificate_hash(), direct_certificate.hash())
  // Existing fixed golden hashes for this configuration remain unchanged.
  assert_eq(sandboxed.chain_hash(), 3271762360128511071UL)
  assert_eq(sandboxed.diagnostic_hash(), 16021490037239663410UL)
  let audit = sandboxed.audit()
  assert_eq(audit.request_id(), "req-parity")
  assert_eq(audit.backend_name(), "in-process-sequential")
  assert_eq(audit.request_summary(), request.summary())
  assert_eq(audit.config_hash(), config.hash())
  assert_eq(audit.status().label(), "succeeded")
}

///|
test "sandbox config canonical serialization round-trips and rejects corrupt input" {
  let config = @sandbox.SandboxConfig::new(
    @sandbox.Gaussian2DMH,
    2,
    @experiment.PrecisionSimF32,
    123UL,
    6,
    800,
    100,
    @sandbox.SandboxQuota::new(8, 1000, 5000, 65536),
    @sandbox.SandboxCapabilities::new(
      ["kernel", "diag"],
      ["sample", "diagnose"],
      true,
      false,
    ),
  )
  let text = config.to_text()
  assert_true(text.has_prefix("SBX1\n"))
  assert_true(text.has_suffix("END\n"))
  let restored = @sandbox.SandboxConfig::from_text(text).unwrap()
  assert_true(config.bitwise_equal(restored))
  assert_eq(config.hash(), restored.hash())
  assert_eq(restored.to_text(), text)
  assert_eq(restored.model().label(), "gaussian_2d_mh")
  assert_eq(restored.dimension(), 2)
  assert_eq(restored.precision().label(), "sim_f32")
  assert_eq(restored.seed(), 123UL)
  assert_eq(restored.n_chains(), 6)
  assert_eq(restored.n_steps(), 800)
  assert_eq(restored.burn_in(), 100)
  assert_eq(restored.quota().max_chains(), 8)
  assert_eq(restored.quota().max_steps(), 1000)
  assert_eq(restored.quota().max_total_samples(), 5000)
  assert_eq(restored.quota().max_output_bytes(), 65536)
  assert_true(restored.capabilities().allow_filesystem())
  assert_true(!restored.capabilities().allow_network())
  assert_eq(restored.capabilities().allowed_modules(), ["diag", "kernel"])
  assert_eq(restored.capabilities().allowed_operations(), ["sample", "diagnose"])
  assert_true(@sandbox.SandboxConfig::from_text("") is None)
  assert_true(@sandbox.SandboxConfig::from_text("SBX1\nEND\n") is None)
  assert_true(@sandbox.SandboxConfig::from_text(text + "extra\n") is None)
  assert_true(
    @sandbox.SandboxConfig::from_text("SBX1\nmodel=unknown\nEND\n") is None,
  )
}

///|
test "sandbox errors are explicit for invalid config, dimension, precision, request, and backend" {
  let backend = @sandbox.InProcessBackend::new()
  let invalid_config = @sandbox.SandboxConfig::new(
    @sandbox.Gaussian2DMH,
    2,
    @experiment.PrecisionF64,
    1UL,
    0,
    10,
    0,
    @sandbox.SandboxQuota::standard(),
    @sandbox.SandboxCapabilities::standard(),
  )
  let invalid_failure = sandbox_expect_failure(
    @sandbox.execute_sandbox(
      Some(backend),
      @sandbox.SandboxRequest::new("invalid-config", invalid_config),
    ),
  )
  assert_eq(invalid_failure.error().label(), "invalid_configuration")
  assert_eq(invalid_failure.audit().status().label(), "failed")
  let bad_dimension = @sandbox.SandboxConfig::new(
    @sandbox.Gaussian2DMH,
    3,
    @experiment.PrecisionF64,
    1UL,
    2,
    10,
    0,
    @sandbox.SandboxQuota::standard(),
    @sandbox.SandboxCapabilities::standard(),
  )
  let dimension_failure = sandbox_expect_failure(
    @sandbox.execute_sandbox(
      Some(backend),
      @sandbox.SandboxRequest::new("bad-dimension", bad_dimension),
    ),
  )
  assert_eq(dimension_failure.error().label(), "dimension_mismatch")
  let unsupported_precision = @sandbox.SandboxConfig::new(
    @sandbox.Gaussian2DMH,
    2,
    @experiment.PrecisionSimF32,
    1UL,
    2,
    10,
    0,
    @sandbox.SandboxQuota::standard(),
    @sandbox.SandboxCapabilities::standard(),
  )
  let precision_failure = sandbox_expect_failure(
    @sandbox.execute_sandbox(
      Some(backend),
      @sandbox.SandboxRequest::new(
        "unsupported-precision", unsupported_precision,
      ),
    ),
  )
  assert_eq(precision_failure.error().label(), "unsupported_precision")
  let valid_config = @sandbox.SandboxConfig::gaussian(1UL, 2, 10, 0)
  let request_failure = sandbox_expect_failure(
    @sandbox.execute_sandbox(
      Some(backend),
      @sandbox.SandboxRequest::new("", valid_config),
    ),
  )
  assert_eq(request_failure.error().label(), "invalid_request")
  let missing : @sandbox.InProcessBackend? = None
  let missing_failure = sandbox_expect_failure(
    @sandbox.execute_sandbox(
      missing,
      @sandbox.SandboxRequest::new("missing-backend", valid_config),
    ),
  )
  assert_eq(missing_failure.error().label(), "missing_backend")
  assert_eq(missing_failure.audit().backend_name(), "missing")
  assert_eq(missing_failure.audit().config_hash(), valid_config.hash())
  let oversized = @sandbox.SandboxConfig::new(
    @sandbox.Gaussian2DMH,
    2,
    @experiment.PrecisionF64,
    1UL,
    100000,
    100000,
    0,
    @sandbox.SandboxQuota::standard(),
    @sandbox.SandboxCapabilities::standard(),
  )
  let kernel_failure = sandbox_expect_failure(
    @sandbox.execute_sandbox(
      Some(backend),
      @sandbox.SandboxRequest::new("kernel-error", oversized),
    ),
  )
  assert_eq(kernel_failure.error().label(), "kernel_invalid_configuration")
  let failure_audit = kernel_failure.audit()
  assert_eq(failure_audit.status().label(), "failed")
  assert_true(failure_audit.chain_hash() is None)
  assert_true(failure_audit.diagnostic_hash() is None)
  assert_true(failure_audit.certificate_hash() is None)
  assert_true(failure_audit.certificate_status() is None)
  match failure_audit.error_reason() {
    Some(reason) => assert_eq(reason, "kernel_invalid_configuration")
    None => fail("failure audit must include an error reason")
  }
}

///|
test "sandbox audit log fields, serialization, and hashes are deterministic" {
  let backend = @sandbox.InProcessBackend::new()
  let config = @sandbox.SandboxConfig::gaussian(2024UL, 4, 250, 50)
  let request_a = @sandbox.SandboxRequest::new("audit-a", config)
  let result_a = match @sandbox.execute_sandbox(Some(backend), request_a) {
    Ok(value) => value
    Err(_) => fail("sandbox execution must succeed")
  }
  let request_b = @sandbox.SandboxRequest::new("audit-a", config)
  let result_b = match @sandbox.execute_sandbox(Some(backend), request_b) {
    Ok(value) => value
    Err(_) => fail("sandbox execution must succeed")
  }
  let audit_a = result_a.audit()
  let audit_b = result_b.audit()
  assert_eq(audit_a.request_id(), "audit-a")
  assert_eq(audit_a.backend_name(), "in-process-sequential")
  assert_eq(audit_a.request_summary(), request_a.summary())
  assert_eq(audit_a.config_hash(), config.hash())
  assert_eq(audit_a.status().label(), "succeeded")
  match audit_a.chain_hash() {
    Some(hash) => assert_eq(hash, result_a.chain_hash())
    None => fail("success audit must include chain hash")
  }
  match audit_a.diagnostic_hash() {
    Some(hash) => assert_eq(hash, result_a.diagnostic_hash())
    None => fail("success audit must include diagnostic hash")
  }
  match audit_a.certificate_hash() {
    Some(hash) => assert_eq(hash, result_a.certificate_hash())
    None => fail("success audit must include certificate hash")
  }
  match audit_a.certificate_status() {
    Some(label) =>
      assert_eq(label, result_a.certificate().overall_status().label())
    None => fail("success audit must include certificate status")
  }
  assert_true(audit_a.error_reason() is None)
  assert_true(audit_a.bitwise_equal(audit_b))
  assert_eq(audit_a.hash(), audit_b.hash())
  assert_eq(audit_a.to_text(), audit_b.to_text())
  let request_c = @sandbox.SandboxRequest::new("audit-c", config)
  let result_c = match @sandbox.execute_sandbox(Some(backend), request_c) {
    Ok(value) => value
    Err(_) => fail("sandbox execution must succeed")
  }
  assert_true(audit_a.hash() != result_c.audit().hash())
  let restored = @sandbox.SandboxAuditLog::from_text(audit_a.to_text()).unwrap()
  assert_true(restored.bitwise_equal(audit_a))
  assert_eq(restored.hash(), audit_a.hash())
  assert_true(@sandbox.SandboxAuditLog::from_text("AUD1\nEND\n") is None)
  assert_true(
    @sandbox.SandboxAuditLog::from_text(audit_a.to_text() + "extra\n") is None,
  )
}

///|
test "sandbox backend hook accepts replaceable implementations" {
  let calls = FixedArray::from_array([0])
  let backend = WrappedSandboxBackend::{
    inner: @sandbox.InProcessBackend::new(),
    calls,
  }
  let config = @sandbox.SandboxConfig::gaussian(2024UL, 4, 250, 50)
  let request = @sandbox.SandboxRequest::new("wrapped", config)
  let result = match @sandbox.execute_sandbox(Some(backend), request) {
    Ok(value) => value
    Err(_) => fail("wrapped backend must succeed")
  }
  assert_eq(calls[0], 1)
  assert_eq(result.audit().request_id(), "wrapped")
  assert_eq(result.chain_hash(), 3271762360128511071UL)
  assert_eq(result.diagnostic_hash(), 16021490037239663410UL)
}
