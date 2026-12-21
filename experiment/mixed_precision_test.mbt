///|
fn mixed_expect_record(
  result : Result[@experiment.MixedPrecisionRecord, @kernel.KernelError],
) -> @experiment.MixedPrecisionRecord raise {
  match result {
    Ok(value) => value
    Err(_) => fail("mixed precision record must succeed")
  }
}

///|
test "mixed precision quantization is deterministic and handles special values" {
  let two_neg_24 = 0x3E70000000000000UL.reinterpret_as_double()
  let two_neg_11 = 0x3F40000000000000UL.reinterpret_as_double()
  let two_neg_22 = 0x3E90000000000000UL.reinterpret_as_double()
  let two_neg_9 = 0x3F60000000000000UL.reinterpret_as_double()
  let normal = 1.2345678901234567
  let bits = normal.reinterpret_as_uint64()
  assert_eq(
    @experiment.quantize_precision(normal, @experiment.PrecisionF64).reinterpret_as_uint64(),
    bits,
  )
  for mode in [@experiment.PrecisionSimF32, @experiment.PrecisionSimF16] {
    let first = @experiment.quantize_precision(normal, mode)
    let second = @experiment.quantize_precision(normal, mode)
    assert_eq(first.reinterpret_as_uint64(), second.reinterpret_as_uint64())
    let quantized_again = @experiment.quantize_precision(first, mode)
    assert_eq(
      quantized_again.reinterpret_as_uint64(),
      first.reinterpret_as_uint64(),
    )
    assert_eq(
      @experiment.quantize_precision(0.0, mode).reinterpret_as_uint64(),
      0x0000000000000000UL,
    )
    assert_eq(
      @experiment.quantize_precision(-0.0, mode).reinterpret_as_uint64(),
      0x8000000000000000UL,
    )
    assert_eq(
      @experiment.quantize_precision(
        0x7FF0000000000000UL.reinterpret_as_double(),
        mode,
      ).reinterpret_as_uint64(),
      0x7FF0000000000000UL,
    )
    assert_eq(
      @experiment.quantize_precision(
        0xFFF0000000000000UL.reinterpret_as_double(),
        mode,
      ).reinterpret_as_uint64(),
      0xFFF0000000000000UL,
    )
    assert_eq(
      @experiment.quantize_precision(
        0x7FF8000000000123UL.reinterpret_as_double(),
        mode,
      ).reinterpret_as_uint64(),
      0x7FF8000000000000UL,
    )
  }
  let tie32_down = 1.0 + two_neg_24
  let tie32_up = 1.0 + 2.0 * two_neg_24 + two_neg_24
  assert_eq(
    @experiment.quantize_precision(tie32_down, @experiment.PrecisionSimF32).reinterpret_as_uint64(),
    0x3FF0000000000000UL,
  )
  assert_eq(
    @experiment.quantize_precision(tie32_up, @experiment.PrecisionSimF32).reinterpret_as_uint64(),
    (1.0 + two_neg_22).reinterpret_as_uint64(),
  )
  let tie16_down = 1.0 + two_neg_11
  let tie16_up = 1.0 + 3.0 * two_neg_11
  assert_eq(
    @experiment.quantize_precision(tie16_down, @experiment.PrecisionSimF16).reinterpret_as_uint64(),
    0x3FF0000000000000UL,
  )
  assert_eq(
    @experiment.quantize_precision(tie16_up, @experiment.PrecisionSimF16).reinterpret_as_uint64(),
    (1.0 + two_neg_9).reinterpret_as_uint64(),
  )
  let near_two = 2.0 - two_neg_11
  assert_eq(
    @experiment.quantize_precision(near_two, @experiment.PrecisionSimF16).reinterpret_as_uint64(),
    0x4000000000000000UL,
  )
  let min_subnormal = 0x0000000000000001UL.reinterpret_as_double()
  assert_eq(
    @experiment.quantize_precision(min_subnormal, @experiment.PrecisionSimF16).reinterpret_as_uint64(),
    0x0000000000000000UL,
  )
  assert_eq(
    @experiment.quantize_precision(
      0x8000000000000001UL.reinterpret_as_double(),
      @experiment.PrecisionSimF16,
    ).reinterpret_as_uint64(),
    0x8000000000000000UL,
  )
}

///|
test "mixed precision coverage helpers classify point estimates" {
  let interval = Some(@detmath.Interval::new(1.0, 2.0))
  assert_eq(@experiment.interval_coverage(1.5, interval).label(), "inside")
  assert_eq(@experiment.interval_coverage(2.5, interval).label(), "outside")
  assert_eq(@experiment.interval_coverage(1.0, None).label(), "unavailable")
  assert_eq(
    @experiment.interval_coverage(
      0x7FF8000000000000UL.reinterpret_as_double(),
      interval,
    ).label(),
    "unavailable",
  )
  assert_eq(
    @experiment.ess_interval_coverage(5.0, interval, false).label(),
    "outside",
  )
  let ess_interval = Some(@detmath.Interval::new(4.0, 10.0))
  assert_eq(
    @experiment.ess_interval_coverage(5.0, ess_interval, false).label(),
    "inside",
  )
  assert_eq(
    @experiment.ess_interval_coverage(4.0, ess_interval, true).label(),
    "inside",
  )
  assert_eq(
    @experiment.ess_interval_coverage(3.5, ess_interval, true).label(),
    "outside",
  )
  assert_eq(
    @experiment.ess_interval_coverage(12.0, ess_interval, true).label(),
    "inside",
  )
  assert_eq(
    @experiment.ess_interval_coverage(12.0, ess_interval, false).label(),
    "outside",
  )
}

///|
test "mixed precision baseline matches existing experiments" {
  let gaussian_config = @experiment.MixedPrecisionConfig::gaussian(
    2026UL,
    @experiment.PrecisionF64,
    4,
    250,
    50,
    1.1,
  )
  let gaussian = mixed_expect_record(
    @experiment.run_mixed_precision_record(gaussian_config),
  )
  let baseline_gaussian = match
    @experiment.run_gaussian_mh(2026UL, 4, 250, 50) {
    Ok(value) => value
    Err(_) => fail("existing gaussian experiment must succeed")
  }
  assert_eq(gaussian.chain_hash(), baseline_gaussian.chain_hash())
  assert_eq(gaussian.diagnostic_hash(), baseline_gaussian.diagnostic_hash())
  assert_true(
    gaussian.acceptance_rate() >= 0.0 && gaussian.acceptance_rate() <= 1.0,
  )
  let ising_config = @experiment.MixedPrecisionConfig::ising(
    4242UL,
    @experiment.PrecisionF64,
    4,
    120,
    20,
    4,
    0.3,
  )
  let ising = mixed_expect_record(
    @experiment.run_mixed_precision_record(ising_config),
  )
  let baseline_ising = match
    @experiment.run_ising_gibbs(4242UL, 4, 120, 20, 4, 0.3) {
    Ok(value) => value
    Err(_) => fail("existing ising experiment must succeed")
  }
  assert_eq(ising.chain_hash(), baseline_ising.chain_hash())
  assert_eq(ising.diagnostic_hash(), baseline_ising.diagnostic_hash())
  assert_eq(ising.acceptance_rate(), 1.0)
}

///|

///|
test "mixed precision records are reproducible and text-stable" {
  let config = @experiment.MixedPrecisionConfig::gaussian(
    2024UL,
    @experiment.PrecisionSimF16,
    2,
    40,
    5,
    1.1,
  )
  let first = mixed_expect_record(
    @experiment.run_mixed_precision_record(config),
  )
  let second = mixed_expect_record(
    @experiment.run_mixed_precision_record(config),
  )
  assert_eq(first.chain_hash(), second.chain_hash())
  assert_eq(first.diagnostic_hash(), second.diagnostic_hash())
  assert_eq(first.to_text(), second.to_text())
  assert_eq(first.text_hash(), second.text_hash())
  assert_eq(
    first.text_hash(),
    @experiment.mixed_precision_text_hash(first.to_text()),
  )
}

///|
test "mixed precision serialization round-trips and rejects corrupt input" {
  let config = @experiment.MixedPrecisionConfig::gaussian(
    2024UL,
    @experiment.PrecisionSimF16,
    2,
    30,
    5,
    1.1,
  )
  let record = mixed_expect_record(
    @experiment.run_mixed_precision_record(config),
  )
  let text = record.to_text()
  assert_eq(record.to_text(), text)
  let restored = @experiment.MixedPrecisionRecord::from_text(text).unwrap()
  assert_eq(restored.to_text(), text)
  assert_eq(restored.text_hash(), record.text_hash())
  assert_eq(restored.chain_hash(), record.chain_hash())
  assert_eq(restored.diagnostic_hash(), record.diagnostic_hash())
  assert_eq(
    restored.acceptance_rate().reinterpret_as_uint64(),
    record.acceptance_rate().reinterpret_as_uint64(),
  )
  assert_true(@experiment.MixedPrecisionRecord::from_text("") is None)
  assert_true(
    @experiment.MixedPrecisionRecord::from_text(
      text.replace_all(old="MPX1", new="MPX2"),
    )
    is None,
  )
  assert_true(
    @experiment.MixedPrecisionRecord::from_text(
      text[:text.length() - 4].to_owned(),
    )
    is None,
  )
  assert_true(
    @experiment.MixedPrecisionRecord::from_text(text + "junk\n") is None,
  )
  assert_true(
    @experiment.MixedPrecisionRecord::from_text(
      text.replace_all(old="seed=00000000000007E8", new="seed=ZZZZ0000000007E8"),
    )
    is None,
  )
}

///|
test "mixed precision suite golden results and precision changes" {
  let records = match @experiment.run_mixed_precision_suite() {
    Ok(value) => value
    Err(_) => fail("mixed precision suite must succeed")
  }
  assert_eq(records.length(), 6)
  let g64 = records[0]
  let g32 = records[1]
  let g16 = records[2]
  let i64 = records[3]
  let i32 = records[4]
  let i16 = records[5]
  assert_eq(g64.config().precision().label(), "f64")
  assert_eq(g32.config().precision().label(), "sim_f32")
  assert_eq(g16.config().precision().label(), "sim_f16")
  assert_eq(i64.config().model().label(), "ising_2d_gibbs")
  assert_eq(g64.acceptance_rate(), 0.691)
  assert_eq(g32.acceptance_rate(), 0.691)
  assert_eq(g16.acceptance_rate(), 0.683)
  assert_true(g64.acceptance_rate() != g16.acceptance_rate())
  assert_eq(g64.chain_hash(), 3271762360128511071UL)
  assert_eq(g64.diagnostic_hash(), 16021490037239663410UL)
  assert_eq(g64.text_hash(), 15796413333811559112UL)
  assert_eq(g32.chain_hash(), 12973448680154756919UL)
  assert_eq(g32.diagnostic_hash(), 9957446642210064736UL)
  assert_eq(g32.text_hash(), 8651756802725718817UL)
  assert_eq(g16.chain_hash(), 3084304418068579363UL)
  assert_eq(g16.diagnostic_hash(), 14152146442073386685UL)
  assert_eq(g16.text_hash(), 17596946203380213701UL)
  assert_eq(i64.acceptance_rate(), 1.0)
  assert_eq(i64.chain_hash(), 11686785285317667368UL)
  assert_eq(i64.diagnostic_hash(), 1908322809518593718UL)
  assert_eq(i64.text_hash(), 5808180413276893721UL)
  assert_eq(i32.chain_hash(), 11686785285317667368UL)
  assert_eq(i32.diagnostic_hash(), 1908322809518593718UL)
  assert_eq(i32.text_hash(), 9737852687081990184UL)
  assert_eq(i16.chain_hash(), 17711974131914019600UL)
  assert_eq(i16.diagnostic_hash(), 1758650542852721483UL)
  assert_eq(i16.text_hash(), 15696329193810843312UL)
  assert_true(g64.chain_hash() != g32.chain_hash())
  assert_true(g64.chain_hash() != g16.chain_hash())
  assert_true(i64.chain_hash() != i16.chain_hash())
  assert_true(i64.text_hash() != i32.text_hash())
  for record in [g64, g32, g16, i64, i32, i16] {
    assert_eq(record.n_params(), 2)
    assert_eq(record.overall_certificate_status(), "failed")
    assert_eq(record.overall_certificate_reason(), "rhat_above_threshold")
    let p0 = record.parameter(0)
    assert_eq(p0.certificate_status(), "failed")
    assert_true(p0.r_hat_interval() is Some(_))
    assert_true(p0.ess_interval() is Some(_))
    assert_true(p0.mcse_interval() is Some(_))
    assert_eq(p0.r_hat_coverage().label(), "inside")
    assert_eq(p0.ess_coverage().label(), "inside")
    assert_eq(p0.mcse_coverage().label(), "inside")
    assert_true(!p0.ess_conservative())
    let p1 = record.parameter(1)
    assert_eq(p1.r_hat_coverage().label(), "inside")
    assert_eq(p1.ess_coverage().label(), "inside")
    assert_eq(p1.mcse_coverage().label(), "inside")
  }
}
