///|
/// Deterministic xoshiro256** pseudo-random number generator.
///
/// The generator uses only fixed-width integer operations, so it produces the
/// same stream on wasm, wasm-gc, js, and native. State serialization is a
/// canonical 32-byte little-endian encoding of the four 64-bit state words.
pub struct Rng {
  priv state : FixedArray[UInt64]
}

///|
fn rotl64(x : UInt64, shift : Int32) -> UInt64 {
  (x << shift) | (x >> (64 - shift))
}

///|
/// One SplitMix64 mixing step.
///
/// This is the reference SplitMix64 output function for an input state that is
/// advanced once by the golden-ratio increment before mixing.
pub fn splitmix64(state : UInt64) -> UInt64 {
  let z0 = state + 0x9E3779B97F4A7C15UL
  let z1 = (z0 ^ (z0 >> 30)) * 0xBF58476D1CE4E5B9UL
  let z2 = (z1 ^ (z1 >> 27)) * 0x94D049BB133111EBUL
  z2 ^ (z2 >> 31)
}

///|
/// Construct an RNG state from four explicit 64-bit words.
///
/// The all-zero state is forbidden by xoshiro256**; it is replaced with a
/// fixed non-zero state to keep public construction total.
pub fn Rng::from_state(
  s0 : UInt64,
  s1 : UInt64,
  s2 : UInt64,
  s3 : UInt64,
) -> Rng {
  if s0 == 0UL && s1 == 0UL && s2 == 0UL && s3 == 0UL {
    return Rng::from_state(
      0x9E3779B97F4A7C15UL, 0xBF58476D1CE4E5B9UL, 0x94D049BB133111EBUL, 0x2545F4914F6CDD1DUL,
    )
  }
  let state = FixedArray::make(4, 0UL)
  state[0] = s0
  state[1] = s1
  state[2] = s2
  state[3] = s3
  { state, }
}

///|
/// Deterministically seed xoshiro256** from one 64-bit seed using SplitMix64.
pub fn Rng::from_seed(seed : UInt64) -> Rng {
  let gamma = 0x9E3779B97F4A7C15UL
  Rng::from_state(
    splitmix64(seed),
    splitmix64(seed + gamma),
    splitmix64(seed + gamma * 2UL),
    splitmix64(seed + gamma * 3UL),
  )
}

///|
pub fn Rng::clone(self : Rng) -> Rng {
  Rng::from_state(self.state[0], self.state[1], self.state[2], self.state[3])
}

///|
/// Return the next 64-bit output and advance the state.
pub fn Rng::next_u64(self : Rng) -> UInt64 {
  let result = rotl64(self.state[1] * 5UL, 7) * 9UL
  let t = self.state[1] << 17
  self.state[2] = self.state[2] ^ self.state[0]
  self.state[3] = self.state[3] ^ self.state[1]
  self.state[1] = self.state[1] ^ self.state[2]
  self.state[0] = self.state[0] ^ self.state[3]
  self.state[2] = self.state[2] ^ t
  self.state[3] = rotl64(self.state[3], 45)
  result
}

///|
/// Return the high 32 bits of the next 64-bit output.
pub fn Rng::next_u32(self : Rng) -> UInt32 {
  (self.next_u64() >> 32).to_uint()
}

///|
/// Return a double uniformly distributed over `[0, 1)` with 53 random bits.
pub fn Rng::uniform_open01(self : Rng) -> Double {
  (self.next_u64() >> 11).to_double() * 1.1102230246251565e-16
}

///|
/// Return an unbiased integer in `[0, upper_bound)`.
pub fn Rng::next_below(self : Rng, upper_bound : Int32) -> Int32 {
  if upper_bound <= 0 {
    abort("upper_bound must be positive")
  }
  let bound = upper_bound.to_uint64()
  let threshold = (0UL - bound) % bound
  let mut value = self.next_u64()
  while value < threshold {
    value = self.next_u64()
  }
  (value % bound).to_int()
}

///|
fn push_u64_le(out : Array[Byte], value : UInt64) -> Unit {
  for i in 0..<8 {
    out.push(((value >> (8 * i)) & 0xFFUL).to_byte())
  }
}

///|
fn read_u64_le(bytes : Bytes, offset : Int32) -> UInt64 {
  let mut value = 0UL
  for i in 0..<8 {
    value = value | (bytes[offset + i].to_uint64() << (8 * i))
  }
  value
}

///|
/// Canonical little-endian serialization of the 32-byte RNG state.
pub fn Rng::to_bytes(self : Rng) -> Bytes {
  let out : Array[Byte] = []
  for i in 0..<4 {
    push_u64_le(out, self.state[i])
  }
  Bytes::from_array(out[:])
}

///|
/// Restore an RNG from its canonical 32-byte state representation.
pub fn Rng::from_bytes(bytes : Bytes) -> Rng? {
  guard bytes.length() == 32 else { return None }
  let s0 = read_u64_le(bytes, 0)
  let s1 = read_u64_le(bytes, 8)
  let s2 = read_u64_le(bytes, 16)
  let s3 = read_u64_le(bytes, 24)
  if s0 == 0UL && s1 == 0UL && s2 == 0UL && s3 == 0UL {
    return None
  }
  Some(Rng::from_state(s0, s1, s2, s3))
}

///|
fn fnv_mix_u64(hash : UInt64, value : UInt64) -> UInt64 {
  let mut result = hash
  for i in 0..<8 {
    let byte = (value >> (8 * i)) & 0xFFUL
    result = (result ^ byte) * 1099511628211UL
  }
  result
}

///|
/// Deterministic FNV-1a 64-bit fingerprint of the current state.
pub fn Rng::state_hash(self : Rng) -> UInt64 {
  let mut hash = 14695981039346656037UL
  for i in 0..<4 {
    hash = fnv_mix_u64(hash, self.state[i])
  }
  hash
}

///|
/// Consume `count` outputs and return their deterministic FNV-1a 64-bit hash.
pub fn Rng::output_hash(self : Rng, count : Int32) -> UInt64 {
  let mut hash = 14695981039346656037UL
  for _ in 0..<count {
    hash = fnv_mix_u64(hash, self.next_u64())
  }
  hash
}
