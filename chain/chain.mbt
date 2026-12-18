///|
/// Data model for multi-chain, multi-parameter MCMC output.
///
/// The payload is stored as a flattened `n_chains x n_steps x n_params`
/// array of IEEE-754 doubles. Index order is chain-major, then step, then
/// parameter: `((chain * n_steps) + step) * n_params + param`.

///|
pub struct ChainMetadata {
  priv seed : UInt64
  priv model_name : String
  priv kernel_name : String
}

///|
pub fn ChainMetadata::new(
  seed : UInt64,
  model_name : String,
  kernel_name : String,
) -> ChainMetadata {
  { seed, model_name, kernel_name, }
}

///|
pub fn ChainMetadata::seed(self : ChainMetadata) -> UInt64 {
  self.seed
}

///|
pub fn ChainMetadata::model_name(self : ChainMetadata) -> String {
  self.model_name
}

///|
pub fn ChainMetadata::kernel_name(self : ChainMetadata) -> String {
  self.kernel_name
}

///|
pub fn ChainMetadata::bitwise_equal(
  self : ChainMetadata,
  other : ChainMetadata,
) -> Bool {
  self.seed == other.seed &&
  self.model_name == other.model_name &&
  self.kernel_name == other.kernel_name
}

///|
pub struct Chains {
  priv n_chains : Int32
  priv n_steps : Int32
  priv n_params : Int32
  priv data : FixedArray[Double]
  priv metadata : ChainMetadata
}

///|
/// Construct a chain container from an existing flattened payload.
///
/// Returns `None` when a dimension is non-positive or the payload length does
/// not equal `n_chains * n_steps * n_params`.
pub fn Chains::new(
  n_chains : Int32,
  n_steps : Int32,
  n_params : Int32,
  data : FixedArray[Double],
  metadata : ChainMetadata,
) -> Chains? {
  if n_chains <= 0 || n_steps <= 0 || n_params <= 0 {
    return None
  }
  let expected = n_chains.to_int64() * n_steps.to_int64() * n_params.to_int64()
  if expected != data.length().to_int64() {
    return None
  }
  Some({ n_chains, n_steps, n_params, data, metadata, })
}

///|
/// Allocate a zero-filled chain container with validated dimensions.
pub fn Chains::zeros(
  n_chains : Int32,
  n_steps : Int32,
  n_params : Int32,
  metadata : ChainMetadata,
) -> Chains? {
  if n_chains <= 0 || n_steps <= 0 || n_params <= 0 {
    return None
  }
  let total = n_chains.to_int64() * n_steps.to_int64() * n_params.to_int64()
  if total > 2147483647L {
    return None
  }
  let data = FixedArray::make(total.to_int(), 0.0)
  Some({ n_chains, n_steps, n_params, data, metadata, })
}

///|
pub fn Chains::n_chains(self : Chains) -> Int32 {
  self.n_chains
}

///|
pub fn Chains::n_steps(self : Chains) -> Int32 {
  self.n_steps
}

///|
pub fn Chains::n_params(self : Chains) -> Int32 {
  self.n_params
}

///|
pub fn Chains::n_samples(self : Chains) -> Int32 {
  self.n_chains * self.n_steps
}

///|
pub fn Chains::metadata(self : Chains) -> ChainMetadata {
  self.metadata
}

///|
fn chain_offset(
  self : Chains,
  chain : Int32,
  step : Int32,
  param : Int32,
) -> Int32 {
  (chain * self.n_steps + step) * self.n_params + param
}

///|
pub fn Chains::get(
  self : Chains,
  chain : Int32,
  step : Int32,
  param : Int32,
) -> Double {
  self.data[chain_offset(self, chain, step, param)]
}

///|
pub fn Chains::set(
  self : Chains,
  chain : Int32,
  step : Int32,
  param : Int32,
  value : Double,
) -> Unit {
  self.data[chain_offset(self, chain, step, param)] = value
}

///|
/// Copy of the raw payload in canonical flattened order.
pub fn Chains::to_data(self : Chains) -> FixedArray[Double] {
  let out = FixedArray::make(self.data.length(), 0.0)
  for i in 0..<self.data.length() {
    out[i] = self.data[i]
  }
  out
}

///|
/// Copy one parameter series from one chain.
pub fn Chains::series(
  self : Chains,
  chain : Int32,
  param : Int32,
) -> FixedArray[Double] {
  let out = FixedArray::make(self.n_steps, 0.0)
  for step in 0..<self.n_steps {
    out[step] = self.get(chain, step, param)
  }
  out
}

///|
/// Bit-exact comparison of dimensions, metadata, and every stored double.
///
/// `-0.0` and `+0.0` are distinct, and NaN payloads must match bit-for-bit.
pub fn Chains::bitwise_equal(self : Chains, other : Chains) -> Bool {
  if self.n_chains != other.n_chains ||
    self.n_steps != other.n_steps ||
    self.n_params != other.n_params {
    return false
  }
  if !self.metadata.bitwise_equal(other.metadata) {
    return false
  }
  for i in 0..<self.data.length() {
    if self.data[i].reinterpret_as_uint64() !=
      other.data[i].reinterpret_as_uint64() {
      return false
    }
  }
  true
}

///|
fn push_u32_le(out : Array[Byte], value : UInt32) -> Unit {
  for i in 0..<4 {
    out.push(((value >> (8 * i)) & 0xFFU).to_byte())
  }
}

///|
fn push_u64_le(out : Array[Byte], value : UInt64) -> Unit {
  for i in 0..<8 {
    out.push(((value >> (8 * i)) & 0xFFUL).to_byte())
  }
}

///|
fn push_string_utf32le(out : Array[Byte], value : String) -> Unit {
  let chars : Array[Char] = []
  for c in value {
    chars.push(c)
  }
  push_u32_le(out, chars.length().reinterpret_as_uint())
  for c in chars {
    push_u32_le(out, c.to_int().reinterpret_as_uint())
  }
}

///|
fn read_u32_le(bytes : Bytes, offset : Int32) -> UInt32 {
  let mut value = 0U
  for i in 0..<4 {
    value = value | (bytes[offset + i].to_uint() << (8 * i))
  }
  value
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
fn valid_code_point(code : Int32) -> Bool {
  code >= 0 && code <= 0x10FFFF && !(code >= 0xD800 && code <= 0xDFFF)
}

///|
fn read_string_utf32le(
  bytes : Bytes,
  offset : Int32,
  end : Int32,
) -> (String, Int32)? {
  if offset + 4 > end {
    return None
  }
  let count = read_u32_le(bytes, offset).to_int64()
  let mut pos = offset + 4
  if count < 0L || count * 4L > (end - pos).to_int64() {
    return None
  }
  let chars : Array[Char] = []
  for _ in 0..<count.to_int() {
    let code = read_u32_le(bytes, pos)
    if code > 0x10FFFFU {
      return None
    }
    let code_i = code.reinterpret_as_int()
    if !valid_code_point(code_i) {
      return None
    }
    chars.push(code_i.unsafe_to_char())
    pos = pos + 4
  }
  Some((String::from_array(chars[:]), pos))
}

///|
/// Canonical binary serialization.
///
/// Layout (all integers little-endian):
/// - magic `MCMC` (4 bytes), format version 1 (1 byte)
/// - `n_chains`, `n_steps`, `n_params` (u32 each)
/// - metadata seed (u64), model name, kernel name (u32 char count + UTF-32LE)
/// - payload doubles as raw IEEE-754 bit patterns (u64 each)
pub fn Chains::to_bytes(self : Chains) -> Bytes {
  let out : Array[Byte] = []
  out.push(b'M')
  out.push(b'C')
  out.push(b'M')
  out.push(b'C')
  out.push(b'\x01')
  push_u32_le(out, self.n_chains.reinterpret_as_uint())
  push_u32_le(out, self.n_steps.reinterpret_as_uint())
  push_u32_le(out, self.n_params.reinterpret_as_uint())
  push_u64_le(out, self.metadata.seed)
  push_string_utf32le(out, self.metadata.model_name)
  push_string_utf32le(out, self.metadata.kernel_name)
  for i in 0..<self.data.length() {
    push_u64_le(out, self.data[i].reinterpret_as_uint64())
  }
  Bytes::from_array(out[:])
}

///|
/// Restore a chain container from its canonical binary serialization.
///
/// Returns `None` for bad magic, unsupported versions, truncated input,
/// trailing bytes, invalid dimensions, or invalid UTF-32 code points.
pub fn Chains::from_bytes(bytes : Bytes) -> Chains? {
  if bytes.length() < 5 {
    return None
  }
  if bytes[0] != b'M' ||
    bytes[1] != b'C' ||
    bytes[2] != b'M' ||
    bytes[3] != b'C' ||
    bytes[4] != b'\x01' {
    return None
  }
  let end = bytes.length()
  if end < 17 {
    return None
  }
  let n_chains_u = read_u32_le(bytes, 5)
  let n_steps_u = read_u32_le(bytes, 9)
  let n_params_u = read_u32_le(bytes, 13)
  if n_chains_u == 0U || n_steps_u == 0U || n_params_u == 0U {
    return None
  }
  if n_chains_u > 2147483647U ||
    n_steps_u > 2147483647U ||
    n_params_u > 2147483647U {
    return None
  }
  if end < 25 {
    return None
  }
  let seed = read_u64_le(bytes, 17)
  let model_parsed = read_string_utf32le(bytes, 25, end)
  let model_name = match model_parsed {
    Some(pair) => pair.0
    None => return None
  }
  let after_model = match model_parsed {
    Some(pair) => pair.1
    None => return None
  }
  let kernel_parsed = read_string_utf32le(bytes, after_model, end)
  let kernel_name = match kernel_parsed {
    Some(pair) => pair.0
    None => return None
  }
  let after_kernel = match kernel_parsed {
    Some(pair) => pair.1
    None => return None
  }
  let n_chains = n_chains_u.reinterpret_as_int()
  let n_steps = n_steps_u.reinterpret_as_int()
  let n_params = n_params_u.reinterpret_as_int()
  let total = n_chains.to_int64() * n_steps.to_int64() * n_params.to_int64()
  if total > 2147483647L {
    return None
  }
  let payload_bytes = total * 8L
  if payload_bytes != (end - after_kernel).to_int64() {
    return None
  }
  let data = FixedArray::make(total.to_int(), 0.0)
  for i in 0..<data.length() {
    data[i] = read_u64_le(bytes, after_kernel + i * 8).reinterpret_as_double()
  }
  let metadata = ChainMetadata::new(seed, model_name, kernel_name)
  Some({ n_chains, n_steps, n_params, data, metadata, })
}

///|
/// Deterministic FNV-1a 64-bit fingerprint of the canonical serialization.
pub fn Chains::hash(self : Chains) -> UInt64 {
  let bytes = self.to_bytes()
  let mut hash = 14695981039346656037UL
  for i in 0..<bytes.length() {
    hash = (hash ^ bytes[i].to_uint64()) * 1099511628211UL
  }
  hash
}
