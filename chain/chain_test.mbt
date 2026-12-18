///|
fn sample_chains() -> @chain.Chains {
  let meta = @chain.ChainMetadata::new(42UL, "gaussian", "mh")
  let chains = @chain.Chains::zeros(2, 3, 2, meta).unwrap()
  chains.set(0, 0, 0, 0.0)
  chains.set(0, 0, 1, -0.0)
  chains.set(0, 1, 0, 1.5)
  chains.set(0, 1, 1, -2.25)
  chains.set(0, 2, 0, 3.0)
  chains.set(0, 2, 1, 4.5)
  chains.set(1, 0, 0, 5.0)
  chains.set(1, 0, 1, 6.0)
  chains.set(1, 1, 0, 7.0)
  chains.set(1, 1, 1, 8.0)
  chains.set(1, 2, 0, 9.0)
  chains.set(1, 2, 1, 10.0)
  chains
}

///|
test "chain dimensions, indexing, and metadata" {
  let chains = sample_chains()
  assert_eq(chains.n_chains(), 2)
  assert_eq(chains.n_steps(), 3)
  assert_eq(chains.n_params(), 2)
  assert_eq(chains.n_samples(), 6)
  assert_eq(chains.get(0, 1, 0), 1.5)
  assert_eq(chains.get(1, 2, 1), 10.0)
  assert_eq(chains.metadata().seed(), 42UL)
  assert_eq(chains.metadata().model_name(), "gaussian")
  assert_eq(chains.metadata().kernel_name(), "mh")
  let series = chains.series(0, 1)
  assert_eq(series.length(), 3)
  assert_eq(series[1], -2.25)
}

///|
test "chain shape validation rejects malformed containers" {
  let meta = @chain.ChainMetadata::new(1UL, "m", "k")
  assert_true(@chain.Chains::zeros(0, 2, 2, meta) is None)
  assert_true(@chain.Chains::zeros(2, -1, 2, meta) is None)
  let data = FixedArray::make(3, 0.0)
  assert_true(@chain.Chains::new(2, 2, 1, data, meta) is None)
}

///|
test "bitwise_equal distinguishes signed zero and NaN payloads" {
  let meta = @chain.ChainMetadata::new(1UL, "m", "k")
  let first = @chain.Chains::zeros(1, 2, 2, meta).unwrap()
  let second = @chain.Chains::zeros(1, 2, 2, meta).unwrap()
  first.set(0, 0, 0, 0.0)
  second.set(0, 0, 0, -0.0)
  assert_true(!first.bitwise_equal(second))
  assert_true(first.hash() != second.hash())
  let nan_a = 0x7FF8000000000001UL.reinterpret_as_double()
  let nan_b = 0x7FF8000000000002UL.reinterpret_as_double()
  first.set(0, 0, 0, nan_a)
  second.set(0, 0, 0, nan_b)
  assert_true(!first.bitwise_equal(second))
  second.set(0, 0, 0, nan_a)
  assert_true(first.bitwise_equal(second))
}

///|
test "binary serialization round-trips bit-exactly" {
  let chains = sample_chains()
  let bytes = chains.to_bytes()
  let restored = @chain.Chains::from_bytes(bytes).unwrap()
  assert_true(chains.bitwise_equal(restored))
  assert_eq(chains.hash(), restored.hash())
  assert_eq(restored.n_chains(), 2)
  assert_eq(restored.n_steps(), 3)
  assert_eq(restored.n_params(), 2)
  assert_eq(restored.get(0, 0, 1).reinterpret_as_uint64(), 0x8000000000000000UL)
  // Canonical serialization is stable across repeated encoding.
  assert_eq(restored.to_bytes(), bytes)
}

///|
test "binary parser rejects corrupt payloads" {
  let chains = sample_chains()
  let bytes = chains.to_bytes()
  assert_true(@chain.Chains::from_bytes(b"") is None)
  assert_true(@chain.Chains::from_bytes(b"MCM") is None)
  let truncated = bytes.to_array()
  assert_true(
    @chain.Chains::from_bytes(
      Bytes::from_array(truncated[:truncated.length() - 1]),
    )
    is None,
  )
  let bad_magic = bytes.to_array()
  bad_magic[0] = b'X'
  assert_true(
    @chain.Chains::from_bytes(Bytes::from_array(bad_magic[:])) is None,
  )
  let bad_version = bytes.to_array()
  bad_version[4] = b'\x02'
  assert_true(
    @chain.Chains::from_bytes(Bytes::from_array(bad_version[:])) is None,
  )
}
