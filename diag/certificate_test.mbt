///|
fn cert_make_iid_chains() -> @chain.Chains {
  let meta = @chain.ChainMetadata::new(11UL, "iid", "sampler")
  let chains = @chain.Chains::zeros(4, 250, 1, meta).unwrap()
  let rng = @rng.Rng::from_seed(11UL)
  for c in 0..<4 {
    for t in 0..<250 {
      chains.set(c, t, 0, rng.uniform_open01())
    }
  }
  chains
}

///|
fn cert_make_shifted_chains() -> @chain.Chains {
  let meta = @chain.ChainMetadata::new(1UL, "shifted", "sampler")
  let chains = @chain.Chains::zeros(2, 50, 1, meta).unwrap()
  let rng = @rng.Rng::from_seed(5UL)
  for c in 0..<2 {
    let offset = if c == 0 { 0.0 } else { 10.0 }
    for t in 0..<50 {
      chains.set(c, t, 0, offset + rng.uniform_open01())
    }
  }
  chains
}

///|
fn cert_make_low_ess_chains() -> @chain.Chains {
  let meta = @chain.ChainMetadata::new(1UL, "drift", "sampler")
  let chains = @chain.Chains::zeros(4, 400, 1, meta).unwrap()
  for c in 0..<4 {
    let offset = c.to_double() * 0.001
    for t in 0..<400 {
      let u = t.to_double() / 399.0
      let wave = if u < 0.5 { 2.0 * u } else { 2.0 - 2.0 * u }
      chains.set(c, t, 0, wave + offset)
    }
  }
  chains
}

///|
fn cert_make_alternating_chains() -> @chain.Chains {
  let meta = @chain.ChainMetadata::new(7UL, "alternating", "sampler")
  let chains = @chain.Chains::zeros(2, 4, 1, meta).unwrap()
  for c in 0..<2 {
    for t in 0..<4 {
      let value = if t % 2 == 0 { 1.0 } else { -1.0 }
      chains.set(c, t, 0, value)
    }
  }
  chains
}

///|
fn cert_require_interval(value : @detmath.Interval?) -> @detmath.Interval raise {
  match value {
    Some(interval) => interval
    None => fail("expected an interval")
  }
}

///|
test "certificate proves iid chains and bounds contain point estimates" {
  let chains = cert_make_iid_chains()
  let report = @diag.diagnose_certified(chains)
  let baseline = @diag.diagnose(chains)
  assert_eq(report.n_chains(), 4)
  assert_eq(report.n_steps(), 250)
  assert_eq(report.n_params(), 1)
  assert_eq(report.r_hat_threshold(), 1.01)
  assert_eq(report.ess_threshold(), 400.0)
  assert_eq(report.overall_status().label(), "proven")
  assert_eq(report.overall_reason().label(), "within_threshold")
  assert_eq(report.underlying_status().label(), "trusted")
  let certificate = report.parameter(0)
  assert_eq(certificate.status().label(), "proven")
  assert_eq(certificate.reason().label(), "within_threshold")
  assert_eq(certificate.underlying_status().label(), "trusted")
  assert_true(!certificate.ess_conservative())
  let r_hat = cert_require_interval(certificate.r_hat_interval())
  let ess = cert_require_interval(certificate.ess_interval())
  let mcse = cert_require_interval(certificate.mcse_interval())
  assert_true(@detmath.det_is_finite(r_hat.lo))
  assert_true(@detmath.det_is_finite(r_hat.hi))
  assert_true(r_hat.hi <= 1.01)
  assert_true(r_hat.contains(baseline.r_hat(0)))
  assert_true(ess.lo >= 400.0)
  assert_true(ess.contains(baseline.ess(0)))
  assert_true(mcse.contains(baseline.mcse(0)))
}

///|
test "certificate refutes chain-shift with high rhat" {
  let chains = cert_make_shifted_chains()
  let report = @diag.diagnose_certified(chains)
  let baseline = @diag.diagnose(chains)
  assert_eq(report.overall_status().label(), "failed")
  assert_eq(report.overall_reason().label(), "rhat_above_threshold")
  assert_eq(report.underlying_status().label(), "high_rhat")
  let certificate = report.parameter(0)
  assert_eq(certificate.status().label(), "failed")
  assert_eq(certificate.reason().label(), "rhat_above_threshold")
  assert_eq(certificate.underlying_status().label(), "high_rhat")
  let r_hat = cert_require_interval(certificate.r_hat_interval())
  assert_true(r_hat.lo > 1.01)
  assert_true(r_hat.contains(baseline.r_hat(0)))
  assert_true(!certificate.ess_conservative())
}

///|
test "certificate marks conservative ESS when a Geyer pair straddles zero" {
  let report = @diag.diagnose_certified(cert_make_alternating_chains())
  let certificate = report.parameter(0)
  assert_true(certificate.ess_conservative())
  assert_eq(certificate.status().label(), "failed")
  assert_eq(
    certificate.reason().label(),
    "ess_below_threshold_conservative_ess",
  )
  assert_eq(certificate.underlying_status().label(), "low_ess")
  let ess = cert_require_interval(certificate.ess_interval())
  assert_true(ess.hi < 400.0)
  assert_true(certificate.r_hat_interval() is Some(_))
  assert_true(certificate.mcse_interval() is Some(_))
}

///|
test "certificate refutes low ESS chains through interval bounds" {
  let report = @diag.diagnose_certified(cert_make_low_ess_chains())
  let certificate = report.parameter(0)
  assert_eq(certificate.status().label(), "failed")
  assert_eq(certificate.reason().label(), "ess_below_threshold")
  assert_eq(certificate.underlying_status().label(), "low_ess")
  assert_true(!certificate.ess_conservative())
  let ess = cert_require_interval(certificate.ess_interval())
  assert_true(ess.hi < 400.0)
  let r_hat = cert_require_interval(certificate.r_hat_interval())
  assert_true(r_hat.hi <= 1.01)
  assert_true(certificate.mcse_interval() is Some(_))
}

///|
fn cert_assert_insufficient(chains : @chain.Chains) -> Unit raise {
  let report = @diag.diagnose_certified(chains)
  assert_eq(report.overall_status().label(), "failed")
  assert_eq(report.overall_reason().label(), "insufficient_samples")
  assert_eq(report.underlying_status().label(), "insufficient_samples")
  let certificate = report.parameter(0)
  assert_eq(certificate.status().label(), "failed")
  assert_eq(certificate.reason().label(), "insufficient_samples")
  assert_true(certificate.r_hat_interval() is None)
  assert_true(certificate.ess_interval() is None)
  assert_true(certificate.mcse_interval() is None)
  assert_true(!certificate.ess_conservative())
}

///|
test "certificate fails insufficient samples" {
  let meta = @chain.ChainMetadata::new(1UL, "short", "sampler")
  let one_chain = @chain.Chains::zeros(1, 10, 1, meta).unwrap()
  let short = @chain.Chains::zeros(2, 3, 1, meta).unwrap()
  cert_assert_insufficient(one_chain)
  cert_assert_insufficient(short)
}

///|
test "certificate fails non-finite and degenerate chains" {
  let meta = @chain.ChainMetadata::new(1UL, "bad", "sampler")
  let bad = @chain.Chains::zeros(2, 10, 1, meta).unwrap()
  bad.set(0, 0, 0, 0.0)
  bad.set(0, 1, 0, 0x7FF8000000000000UL.reinterpret_as_double())
  let bad_report = @diag.diagnose_certified(bad)
  let bad_cert = bad_report.parameter(0)
  assert_eq(bad_cert.status().label(), "failed")
  assert_eq(bad_cert.reason().label(), "non_finite_input")
  assert_eq(bad_cert.underlying_status().label(), "non_finite")
  assert_true(bad_cert.r_hat_interval() is None)
  let constant = @chain.Chains::zeros(2, 20, 1, meta).unwrap()
  for c in 0..<2 {
    for t in 0..<20 {
      constant.set(c, t, 0, 3.0)
    }
  }
  let constant_report = @diag.diagnose_certified(constant)
  let constant_cert = constant_report.parameter(0)
  assert_eq(constant_cert.status().label(), "failed")
  assert_eq(constant_cert.reason().label(), "degenerate_variance")
  assert_eq(constant_cert.underlying_status().label(), "degenerate_variance")
  assert_true(constant_cert.r_hat_interval() is None)
  let signed_zero = @chain.Chains::zeros(2, 10, 1, meta).unwrap()
  for c in 0..<2 {
    for t in 0..<10 {
      let value = if t % 2 == 0 { 0.0 } else { -0.0 }
      signed_zero.set(c, t, 0, value)
    }
  }
  let zero_report = @diag.diagnose_certified(signed_zero)
  assert_eq(zero_report.parameter(0).status().label(), "failed")
  assert_eq(zero_report.parameter(0).reason().label(), "degenerate_variance")
  let payload_a = @chain.Chains::zeros(2, 10, 1, meta).unwrap()
  let payload_b = @chain.Chains::zeros(2, 10, 1, meta).unwrap()
  for t in 0..<10 {
    let value_a = if t == 0 {
      0x7FF8000000000001UL.reinterpret_as_double()
    } else {
      0.0
    }
    let value_b = if t == 0 {
      0x7FF8000000000002UL.reinterpret_as_double()
    } else {
      0.0
    }
    payload_a.set(0, t, 0, value_a)
    payload_b.set(0, t, 0, value_b)
  }
  let report_a = @diag.diagnose_certified(payload_a)
  let report_b = @diag.diagnose_certified(payload_b)
  assert_eq(report_a.parameter(0).reason().label(), "non_finite_input")
  assert_eq(report_b.parameter(0).reason().label(), "non_finite_input")
  assert_eq(report_a.hash(), report_b.hash())
}

///|
test "certificate reports worst parameter status across parameters" {
  let meta = @chain.ChainMetadata::new(11UL, "mixed", "sampler")
  let chains = @chain.Chains::zeros(4, 250, 2, meta).unwrap()
  let rng = @rng.Rng::from_seed(11UL)
  for c in 0..<4 {
    for t in 0..<250 {
      let value = rng.uniform_open01()
      let offset = if c == 0 { 0.0 } else { 10.0 }
      chains.set(c, t, 0, value)
      chains.set(c, t, 1, value + offset)
    }
  }
  let report = @diag.diagnose_certified(chains)
  assert_eq(report.parameter(0).status().label(), "proven")
  assert_eq(report.parameter(1).status().label(), "failed")
  assert_eq(report.parameter(1).reason().label(), "rhat_above_threshold")
  assert_eq(report.overall_status().label(), "failed")
  assert_eq(report.overall_reason().label(), "rhat_above_threshold")
  assert_eq(report.underlying_status().label(), "high_rhat")
}

///|
test "certificate serialization and hash are deterministic" {
  let iid = @diag.diagnose_certified(cert_make_iid_chains())
  let iid_again = @diag.diagnose_certified(cert_make_iid_chains())
  assert_true(iid.bitwise_equal(iid_again))
  assert_eq(iid.hash(), iid_again.hash())
  assert_eq(iid.hash(), 8333613478096410587UL)
  let bytes = iid.to_bytes()
  let restored = @diag.CertifiedDiagnosticReport::from_bytes(bytes).unwrap()
  assert_true(iid.bitwise_equal(restored))
  assert_eq(restored.to_bytes(), bytes)
  assert_eq(restored.hash(), iid.hash())
  let alternating = @diag.diagnose_certified(cert_make_alternating_chains())
  let alternating_bytes = alternating.to_bytes()
  let alternating_restored = @diag.CertifiedDiagnosticReport::from_bytes(
    alternating_bytes,
  ).unwrap()
  assert_true(alternating.bitwise_equal(alternating_restored))
  assert_true(alternating_restored.parameter(0).ess_conservative())
  assert_eq(
    alternating_restored.overall_reason().label(),
    "ess_below_threshold_conservative_ess",
  )
  assert_eq(alternating.hash(), 5908222938292943109UL)
  let shifted = @diag.diagnose_certified(cert_make_shifted_chains())
  assert_true(iid.hash() != shifted.hash())
  assert_true(alternating.hash() != shifted.hash())
  assert_true(@diag.CertifiedDiagnosticReport::from_bytes(b"") is None)
  let truncated = bytes.to_array()
  assert_true(
    @diag.CertifiedDiagnosticReport::from_bytes(
      Bytes::from_array(truncated[:truncated.length() - 1]),
    )
    is None,
  )
  let bad_magic = bytes.to_array()
  bad_magic[0] = b'X'
  assert_true(
    @diag.CertifiedDiagnosticReport::from_bytes(Bytes::from_array(bad_magic[:]))
    is None,
  )
  let bad_version = bytes.to_array()
  bad_version[4] = b'\x02'
  assert_true(
    @diag.CertifiedDiagnosticReport::from_bytes(
      Bytes::from_array(bad_version[:]),
    )
    is None,
  )
  let trailing = bytes.to_array()
  trailing.push(b'\x00')
  assert_true(
    @diag.CertifiedDiagnosticReport::from_bytes(Bytes::from_array(trailing[:]))
    is None,
  )
  let bad_status = bytes.to_array()
  bad_status[33] = b'\x09'
  assert_true(
    @diag.CertifiedDiagnosticReport::from_bytes(
      Bytes::from_array(bad_status[:]),
    )
    is None,
  )
}
