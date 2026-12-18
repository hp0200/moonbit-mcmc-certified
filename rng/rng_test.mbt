///|
test "splitmix64 reference vector" {
  assert_eq(@rng.splitmix64(0UL), 0xE220A8397B1DCDAFUL)
}

///|
test "xoshiro256starstar reference stream for seed zero" {
  let rng = @rng.Rng::from_seed(0UL)
  assert_eq(rng.next_u64(), 0x99EC5F36CB75F2B4UL)
  assert_eq(rng.next_u64(), 0xBF6E1F784956452AUL)
  assert_eq(rng.next_u64(), 0x1A5F849D4933E6E0UL)
  assert_eq(rng.next_u64(), 0x6AA594F1262D2D2CUL)
  assert_eq(rng.state_hash(), 0x765595B8DFE78C0DUL)
}

///|
test "output hash is stable across backends" {
  let rng = @rng.Rng::from_seed(0UL)
  assert_eq(rng.output_hash(16), 0xE2DA1791C8B55E28UL)
}

///|
test "state serialization, restore, and clone agree" {
  let rng = @rng.Rng::from_seed(123456789UL)
  for _ in 0..<7 {
    ignore(rng.next_u64())
  }
  let cloned = rng.clone()
  assert_eq(cloned.state_hash(), rng.state_hash())
  let bytes = rng.to_bytes()
  assert_eq(bytes.length(), 32)
  match @rng.Rng::from_bytes(bytes) {
    Some(restored) => {
      assert_eq(restored.state_hash(), rng.state_hash())
      for _ in 0..<16 {
        let expected = rng.next_u64()
        assert_eq(restored.next_u64(), expected)
        assert_eq(cloned.next_u64(), expected)
      }
    }
    None => fail("serialized RNG state must restore")
  }
}

///|
test "invalid serialized states are rejected" {
  assert_true(@rng.Rng::from_bytes(b"short") is None)
  assert_true(@rng.Rng::from_bytes(Bytes::make(32, b'\x00')) is None)
}

///|
test "bounded draws and uniform draws are reproducible" {
  let first = @rng.Rng::from_seed(42UL)
  let second = @rng.Rng::from_seed(42UL)
  for _ in 0..<256 {
    let bounded = first.next_below(17)
    assert_true(bounded >= 0 && bounded < 17)
    assert_eq(second.next_below(17), bounded)
    let unit = first.uniform_open01()
    assert_true(unit >= 0.0 && unit < 1.0)
    assert_eq(
      second.uniform_open01().reinterpret_as_uint64(),
      unit.reinterpret_as_uint64(),
    )
  }
  assert_eq(first.state_hash(), second.state_hash())
}

///|
test "advancing state changes state hash" {
  let rng = @rng.Rng::from_seed(7UL)
  let before = rng.state_hash()
  ignore(rng.next_u64())
  assert_true(rng.state_hash() != before)
}
