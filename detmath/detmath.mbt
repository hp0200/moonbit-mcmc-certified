///|
/// Deterministic numerical primitives implemented with IEEE-754 basic
/// operations and integer bit manipulation only.
///
/// These functions avoid platform libm calls so that all supported MoonBit
/// backends execute the same operation sequence. They are approximations, not
/// correctly-rounded implementations, and their error bounds are engineering
/// bounds documented in `ApproxError`.

///|
fn pos_inf() -> Double {
  0x7FF0000000000000UL.reinterpret_as_double()
}

///|
fn neg_inf() -> Double {
  0xFFF0000000000000UL.reinterpret_as_double()
}

///|
fn canonical_nan() -> Double {
  0x7FF8000000000000UL.reinterpret_as_double()
}

///|
/// Bitwise absolute value; unlike `x.abs()` this explicitly documents that no
/// platform math library is involved.
pub fn det_abs(x : Double) -> Double {
  (x.reinterpret_as_uint64() & 0x7FFFFFFFFFFFFFFFUL).reinterpret_as_double()
}

///|
pub fn det_is_nan(x : Double) -> Bool {
  x != x
}

///|
/// True for finite IEEE-754 doubles (neither NaN nor infinity).
pub fn det_is_finite(x : Double) -> Bool {
  !det_is_nan(x) && x != pos_inf() && x != neg_inf()
}

///|
/// True for positive or negative infinity, and false for NaN.
pub fn det_is_infinite(x : Double) -> Bool {
  !det_is_nan(x) && (x == pos_inf() || x == neg_inf())
}

///|
fn round_near_integral(x : Double) -> Double {
  if x >= 0.0 {
    (x + 0.5).to_int().to_double()
  } else {
    -(-x + 0.5).to_int().to_double()
  }
}

///|
fn scale_pow2(k : Int32) -> Double {
  if k > 1023 {
    return pos_inf()
  }
  if k >= -1022 {
    let exponent_bits = (k + 1023).to_uint64()
    return (exponent_bits << 52).reinterpret_as_double()
  }
  if k >= -1074 {
    return (1UL << (k + 1074)).reinterpret_as_double()
  }
  0.0
}

///|
fn exp_taylor(r : Double) -> Double {
  let coefficients : Array[Double] = [
    1.0, 1.0, 0.5, 0.16666666666666666, 0.041666666666666664, 0.008333333333333333,
    0.001388888888888889, 0.0001984126984126984, 0.0000248015873015873, 0.0000027557319223985893,
    0.0000002755731922398589, 0.000000025052108385441718, 0.00000000208767569878681,
    0.00000000016059043836821615,
  ]
  let mut acc = coefficients[coefficients.length() - 1]
  for i in 1..<coefficients.length() {
    let index = coefficients.length() - 1 - i
    acc = acc * r + coefficients[index]
  }
  acc
}

///|
/// Deterministic approximation of `exp(x)`.
///
/// Domain behaviour is saturating: finite inputs below `-745.0` return `0.0`
/// and finite inputs above `709.7827128933839` return positive infinity.
/// For normal-range inputs the relative error is below `1e-13`.
pub fn det_exp(x : Double) -> Double {
  if det_is_nan(x) {
    return x
  }
  if x > 709.7827128933839 {
    return pos_inf()
  }
  if x < -745.0 {
    return 0.0
  }
  let ln2_hi = 0.6931471803691238
  let ln2_lo = 1.9082149292705877e-10
  let inv_ln2 = 1.4426950408889634
  let scaled = x * inv_ln2
  let kd = round_near_integral(scaled)
  let k = kd.to_int()
  let reduced = x - kd * ln2_hi - kd * ln2_lo
  let approx = exp_taylor(reduced)
  let scale = scale_pow2(k)
  approx * scale
}

///|
fn log_series(m : Double) -> Double {
  let u = (m - 1.0) / (m + 1.0)
  let u2 = u * u
  let mut power = 1.0
  let mut sum = 1.0
  let mut denominator = 3
  while denominator <= 21 {
    power = power * u2
    sum = sum + power / denominator.to_double()
    denominator = denominator + 2
  }
  2.0 * u * sum
}

///|
/// Deterministic approximation of the natural logarithm.
///
/// Positive finite and positive infinite inputs are supported. Non-positive or
/// NaN inputs return the canonical quiet NaN. Relative error on positive
/// normal inputs is below `1e-13`.
pub fn det_log(x : Double) -> Double {
  if det_is_nan(x) {
    return x
  }
  if x == 0.0 || x < 0.0 {
    if x == 0.0 {
      return neg_inf()
    }
    return canonical_nan()
  }
  if x == pos_inf() {
    return x
  }
  let ln2_hi = 0.6931471803691238
  let ln2_lo = 1.9082149292705877e-10
  let mut bits = x.reinterpret_as_uint64()
  let mut exponent_field = ((bits >> 52) & 0x7FFUL).to_int()
  let mut exponent = 0
  if exponent_field == 0 {
    let scaled = x * 18014398509481984.0
    bits = scaled.reinterpret_as_uint64()
    exponent_field = ((bits >> 52) & 0x7FFUL).to_int()
    exponent = exponent_field - 1023 - 54
  } else {
    exponent = exponent_field - 1023
  }
  let mantissa_bits = bits & 0x000FFFFFFFFFFFFFUL
  let mut m = ((0x3FFUL << 52) | mantissa_bits).reinterpret_as_double()
  if m > 1.4142135623730951 {
    m = m * 0.5
    exponent = exponent + 1
  }
  let ln_m = log_series(m)
  let e = exponent.to_double()
  e * ln2_hi + (e * ln2_lo + ln_m)
}

///|
fn sqrt_guess(x : Double) -> Double {
  let bits = x.reinterpret_as_uint64()
  let exponent_field = ((bits >> 52) & 0x7FFUL).to_int()
  let raw_exponent = exponent_field - 1023
  let half_exponent = if raw_exponent >= 0 {
    raw_exponent / 2
  } else {
    (raw_exponent - 1) / 2
  }
  let exponent_bits = (half_exponent + 1023).to_uint64()
  let mantissa_bits = bits & 0x000FFFFFFFFFFFFFUL
  ((exponent_bits << 52) | mantissa_bits).reinterpret_as_double()
}

///|
fn sqrt_positive_normal(x : Double) -> Double {
  let mut y = sqrt_guess(x)
  for _ in 0..<6 {
    y = 0.5 * (y + x / y)
  }
  y
}

///|
/// Deterministic approximation of `sqrt(x)` using bit-based initial guesses
/// and Newton iterations.
pub fn det_sqrt(x : Double) -> Double {
  if det_is_nan(x) {
    return x
  }
  if x == 0.0 {
    return x
  }
  if x < 0.0 {
    return canonical_nan()
  }
  if x == pos_inf() {
    return x
  }
  let exponent_field = ((x.reinterpret_as_uint64() >> 52) & 0x7FFUL).to_int()
  if exponent_field == 0 {
    return sqrt_positive_normal(x * 18014398509481984.0) / 134217728.0
  }
  sqrt_positive_normal(x)
}

///|
/// Conservative approximation error descriptor.
pub struct ApproxError {
  absolute : Double
  relative : Double
}

///|
pub fn ApproxError::new(absolute : Double, relative : Double) -> ApproxError {
  { absolute, relative, }
}

///|
pub fn ApproxError::contains(
  self : ApproxError,
  reference : Double,
  approximation : Double,
) -> Bool {
  det_abs(reference - approximation) <=
  self.absolute + self.relative * det_abs(reference)
}

///|
/// Engineering error bound used by the interval wrapper for `det_exp`.
pub fn exp_error_bound(_x : Double) -> ApproxError {
  ApproxError::new(1.0e-15, 1.0e-13)
}

///|
/// Engineering error bound used by the interval wrapper for `det_log`.
pub fn log_error_bound(_x : Double) -> ApproxError {
  ApproxError::new(1.0e-14, 1.0e-13)
}

///|
/// Engineering error bound used by the interval wrapper for `det_sqrt`.
pub fn sqrt_error_bound(_x : Double) -> ApproxError {
  ApproxError::new(0.0, 1.0e-14)
}

///|
/// Move to the next representable IEEE-754 double toward positive infinity.
pub fn next_up(x : Double) -> Double {
  if det_is_nan(x) {
    return x
  }
  if x == 0.0 {
    return 0x0000000000000001UL.reinterpret_as_double()
  }
  if x == pos_inf() {
    return x
  }
  let bits = x.reinterpret_as_uint64()
  if x > 0.0 {
    (bits + 1UL).reinterpret_as_double()
  } else {
    (bits - 1UL).reinterpret_as_double()
  }
}

///|
/// Move to the next representable IEEE-754 double toward negative infinity.
pub fn next_down(x : Double) -> Double {
  if det_is_nan(x) {
    return x
  }
  if x == 0.0 {
    return 0x8000000000000001UL.reinterpret_as_double()
  }
  if x == neg_inf() {
    return x
  }
  let bits = x.reinterpret_as_uint64()
  if x > 0.0 {
    (bits - 1UL).reinterpret_as_double()
  } else {
    (bits + 1UL).reinterpret_as_double()
  }
}

///|
/// Closed real interval with outward-rounded arithmetic.
pub struct Interval {
  lo : Double
  hi : Double
}

///|
pub enum IntervalError {
  IntervalErrorDivisionByZero
  IntervalErrorDomain
}

///|
pub fn Interval::new(lo : Double, hi : Double) -> Interval {
  if lo <= hi {
    { lo, hi, }
  } else {
    { lo: hi, hi: lo, }
  }
}

///|
pub fn Interval::point(x : Double) -> Interval {
  { lo: x, hi: x, }
}

///|
pub fn Interval::unbounded() -> Interval {
  { lo: neg_inf(), hi: pos_inf(), }
}

///|
pub fn Interval::contains(self : Interval, value : Double) -> Bool {
  value >= self.lo && value <= self.hi
}

///|
pub fn Interval::width(self : Interval) -> Double {
  self.hi - self.lo
}

///|
pub fn Interval::midpoint(self : Interval) -> Double {
  self.lo + 0.5 * (self.hi - self.lo)
}

///|
fn min4(a : Double, b : Double, c : Double, d : Double) -> Double {
  let first = if a < b { a } else { b }
  let second = if c < d { c } else { d }
  if first < second {
    first
  } else {
    second
  }
}

///|
fn max4(a : Double, b : Double, c : Double, d : Double) -> Double {
  let first = if a > b { a } else { b }
  let second = if c > d { c } else { d }
  if first > second {
    first
  } else {
    second
  }
}

///|
pub fn Interval::add(self : Interval, other : Interval) -> Interval {
  Interval::new(next_down(self.lo + other.lo), next_up(self.hi + other.hi))
}

///|
pub fn Interval::sub(self : Interval, other : Interval) -> Interval {
  Interval::new(next_down(self.lo - other.hi), next_up(self.hi - other.lo))
}

///|
pub fn Interval::mul(self : Interval, other : Interval) -> Interval {
  let p0 = self.lo * other.lo
  let p1 = self.lo * other.hi
  let p2 = self.hi * other.lo
  let p3 = self.hi * other.hi
  Interval::new(next_down(min4(p0, p1, p2, p3)), next_up(max4(p0, p1, p2, p3)))
}

///|
pub fn Interval::div(
  self : Interval,
  other : Interval,
) -> Result[Interval, IntervalError] {
  if other.lo <= 0.0 && other.hi >= 0.0 {
    return Err(IntervalErrorDivisionByZero)
  }
  let q0 = self.lo / other.lo
  let q1 = self.lo / other.hi
  let q2 = self.hi / other.lo
  let q3 = self.hi / other.hi
  Ok(
    Interval::new(
      next_down(min4(q0, q1, q2, q3)),
      next_up(max4(q0, q1, q2, q3)),
    ),
  )
}

///|
/// Outward-rounded enclosure of `exp` over an interval using the documented
/// `exp_error_bound`. This is an engineering enclosure, not a machine-checked
/// proof.
pub fn Interval::exp(self : Interval) -> Interval {
  let raw_lo = det_exp(self.lo)
  let raw_hi = det_exp(self.hi)
  let lo = if raw_lo > 0.0 && raw_lo != pos_inf() {
    next_down(raw_lo * (1.0 - 1.0e-13) - 1.0e-15)
  } else {
    raw_lo
  }
  let hi = if raw_hi != pos_inf() {
    next_up(raw_hi * (1.0 + 1.0e-13) + 1.0e-15)
  } else {
    raw_hi
  }
  let clamped_lo = if lo < 0.0 { 0.0 } else { lo }
  Interval::new(clamped_lo, hi)
}

///|
/// Outward-rounded enclosure of `log` for strictly positive intervals.
pub fn Interval::log(self : Interval) -> Result[Interval, IntervalError] {
  if det_is_nan(self.lo) || det_is_nan(self.hi) || self.lo <= 0.0 {
    return Err(IntervalErrorDomain)
  }
  let raw_lo = det_log(self.lo)
  let raw_hi = det_log(self.hi)
  let lo = next_down(raw_lo - det_abs(raw_lo) * 1.0e-13 - 1.0e-14)
  let hi = if self.hi == pos_inf() {
    pos_inf()
  } else {
    next_up(raw_hi + det_abs(raw_hi) * 1.0e-13 + 1.0e-14)
  }
  Ok(Interval::new(lo, hi))
}

///|
/// Outward-rounded enclosure of `sqrt` for non-negative intervals.
pub fn Interval::sqrt(self : Interval) -> Result[Interval, IntervalError] {
  if det_is_nan(self.lo) || det_is_nan(self.hi) || self.lo < 0.0 {
    return Err(IntervalErrorDomain)
  }
  let raw_lo = det_sqrt(self.lo)
  let raw_hi = det_sqrt(self.hi)
  let lo = if raw_lo == 0.0 { 0.0 } else { next_down(raw_lo * (1.0 - 1.0e-14)) }
  let hi = next_up(raw_hi * (1.0 + 1.0e-14))
  Ok(Interval::new(lo, hi))
}
