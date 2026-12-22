///|
test "integer model matches chain offset and serialization layout" {
  let meta = @chain.ChainMetadata::new(7UL, "model", "mh")
  let chains = @chain.Chains::zeros(2, 3, 2, meta).unwrap()
  chains.set(1, 2, 1, 42.5)
  let offset = @proof.chain_offset_model(1, 2, 1, 2, 3, 2)
  assert_eq(offset, 11)
  assert_eq(chains.to_data()[offset], 42.5)
  assert_true(@proof.serialized_dimensions_valid_model(2, 3, 2))
  assert_true(!@proof.serialized_dimensions_valid_model(0, 3, 2))
  assert_eq(@proof.serialized_payload_bytes_model(2, 3, 2), 96L)
  assert_true(@proof.serialized_length_valid_model(2, 3, 2, 96L))
  assert_true(!@proof.serialized_length_valid_model(2, 3, 2, 95L))
  assert_true(!@proof.serialized_length_valid_model(2, 3, 2, 97L))
  assert_true(@proof.dimensions_positive_loop_model(2, 3, 2))
  assert_true(!@proof.dimensions_positive_loop_model(2, 0, 2))
}

///|
test "integer model next_below range matches runtime sampling bounds" {
  assert_eq(@proof.next_below_range_model(23, 17), 6)
  assert_eq(@proof.rejection_sample_model(23UL, 17), 6)
  let rng = @rng.Rng::from_seed(42UL)
  let sample = rng.next_below(17)
  assert_true(0 <= sample && sample < 17)
}

///|
test "integer model matches sandbox configuration positive invariants" {
  let valid_config = @sandbox.SandboxConfig::new(
    @sandbox.Gaussian2DMH,
    2,
    @experiment.PrecisionF64,
    2024UL,
    4,
    250,
    50,
    @sandbox.SandboxQuota::new(64, 100000, 1000000, 1073741824),
    @sandbox.SandboxCapabilities::standard(),
  )
  assert_true(valid_config.is_valid())
  assert_true(
    @proof.sandbox_config_valid_model(
      2, 4, 250, 50, 64, 100000, 1000000, 1073741824,
    ),
  )
  assert_true(@proof.sandbox_dimension_valid_model(2))
  assert_true(!@proof.sandbox_dimension_valid_model(0))
  assert_true(@proof.sandbox_quota_valid_model(64, 100000, 1000000, 1073741824))
  assert_true(!@proof.sandbox_quota_valid_model(64, 0, 1000000, 1073741824))
  assert_true(
    !@proof.sandbox_config_valid_model(
      0, 4, 250, 50, 64, 100000, 1000000, 1073741824,
    ),
  )
}
