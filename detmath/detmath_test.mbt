///|
fn assert_close(
  actual : Double,
  expected : Double,
  tolerance : Double,
) -> Unit raise {
  assert_true(@detmath.det_abs(actual - expected) <= tolerance)
}

///|
test "exp accuracy against reference values" {
  assert_close(@detmath.det_exp(0.0), 1.0, 1.0e-15)
  assert_close(@detmath.det_exp(1.0), 2.718281828459045, 1.0e-12)
  assert_close(@detmath.det_exp(-1.0), 0.36787944117144233, 1.0e-12)
  assert_close(@detmath.det_exp(10.0), 22026.465794806718, 1.0e-10)
  assert_close(@detmath.det_exp(-10.0), 0.00004539992976248485, 1.0e-15)
  assert_close(@detmath.det_exp(700.0), 1.0142320547350045e304, 1.0e-13)
}

///|
test "log accuracy and subnormal support" {
  assert_close(@detmath.det_log(1.0), 0.0, 0.0)
  assert_close(@detmath.det_log(2.0), 0.6931471805599453, 1.0e-12)
  assert_close(@detmath.det_log(0.5), -0.6931471805599453, 1.0e-12)
  assert_close(@detmath.det_log(10.0), 2.302585092994046, 1.0e-12)
  assert_close(@detmath.det_log(1.0e-300), -690.7755278982137, 1.0e-10)
  let min_subnormal = 0x0000000000000001UL.reinterpret_as_double()
  assert_close(@detmath.det_log(min_subnormal), -744.4400719213812, 1.0e-10)
  assert_close(@detmath.det_log(@detmath.det_exp(1.5)), 1.5, 1.0e-12)
}

///|
test "sqrt accuracy and special values" {
  assert_close(@detmath.det_sqrt(0.0), 0.0, 0.0)
  assert_close(@detmath.det_sqrt(1.0), 1.0, 0.0)
  assert_close(@detmath.det_sqrt(2.0), 1.4142135623730951, 1.0e-14)
  assert_close(@detmath.det_sqrt(1.0e300), 1.0e150, 1.0e-13)
  let min_subnormal = 0x0000000000000001UL.reinterpret_as_double()
  assert_close(
    @detmath.det_sqrt(min_subnormal),
    2.2227587494850775e-162,
    1.0e-13,
  )
  assert_close(@detmath.det_sqrt(-0.0), -0.0, 0.0)
  assert_true(@detmath.det_is_nan(@detmath.det_sqrt(-1.0)))
}

///|
test "special value policies" {
  assert_eq(
    @detmath.det_exp(1000.0).reinterpret_as_uint64(),
    0x7FF0000000000000UL,
  )
  assert_eq(
    @detmath.det_exp(-800.0).reinterpret_as_uint64(),
    0x0000000000000000UL,
  )
  assert_eq(@detmath.det_log(0.0).reinterpret_as_uint64(), 0xFFF0000000000000UL)
  assert_true(@detmath.det_is_nan(@detmath.det_log(-1.0)))
  assert_true(
    @detmath.det_is_nan(
      @detmath.det_log(0x7FF8000000000000UL.reinterpret_as_double()),
    ),
  )
}

///|
test "cross-backend bit-exact math constants" {
  let exp_cases : Array[(Double, UInt64)] = [
    (-10.0, 0x3F07CD79B5647C9AUL),
    (-1.0, 0x3FD78B56362CEF38UL),
    (0.0, 0x3FF0000000000000UL),
    (1.0, 0x4005BF0A8B14576AUL),
    (1.5, 0x4011ED3FE64FC541UL),
    (2.5, 0x40285D6FD931E0BBUL),
    (10.0, 0x40D5829DCF950560UL),
    (700.0, 0x7F0D945DF4F8EC8EUL),
  ]
  for pair in exp_cases {
    assert_eq(@detmath.det_exp(pair.0).reinterpret_as_uint64(), pair.1)
  }
  let log_cases : Array[(Double, UInt64)] = [
    (0.5, 0xBFE62E42FEFA39EFUL),
    (1.0, 0x0000000000000000UL),
    (2.0, 0x3FE62E42FEFA39EFUL),
    (10.0, 0x40026BB1BBB55516UL),
    (1.0e-300, 0xC085963447F87FB5UL),
    (0x0000000000000001UL.reinterpret_as_double(), 0xC0874385446D71C3UL),
  ]
  for pair in log_cases {
    assert_eq(@detmath.det_log(pair.0).reinterpret_as_uint64(), pair.1)
  }
  let sqrt_cases : Array[(Double, UInt64)] = [
    (0.25, 0x3FE0000000000000UL),
    (2.0, 0x3FF6A09E667F3BCCUL),
    (3.0, 0x3FFBB67AE8584CAAUL),
    (1.0e300, 0x5F138D352E5096AFUL),
    (0x0000000000000001UL.reinterpret_as_double(), 0x1E60000000000000UL),
  ]
  for pair in sqrt_cases {
    assert_eq(@detmath.det_sqrt(pair.0).reinterpret_as_uint64(), pair.1)
  }
}

///|
test "next_up and next_down move one ulp" {
  assert_eq(@detmath.next_up(0.0).reinterpret_as_uint64(), 0x0000000000000001UL)
  assert_eq(
    @detmath.next_down(0.0).reinterpret_as_uint64(),
    0x8000000000000001UL,
  )
  assert_eq(@detmath.next_up(1.0).reinterpret_as_uint64(), 0x3FF0000000000001UL)
  assert_eq(
    @detmath.next_down(1.0).reinterpret_as_uint64(),
    0x3FEFFFFFFFFFFFFFUL,
  )
  assert_eq(
    @detmath.next_up(-1.0).reinterpret_as_uint64(),
    0xBFEFFFFFFFFFFFFFUL,
  )
  assert_eq(
    @detmath.next_down(1.0).reinterpret_as_uint64(),
    0x3FEFFFFFFFFFFFFFUL,
  )
  let pos_inf = 0x7FF0000000000000UL.reinterpret_as_double()
  let neg_inf = 0xFFF0000000000000UL.reinterpret_as_double()
  assert_eq(
    @detmath.next_down(pos_inf).reinterpret_as_uint64(),
    0x7FEFFFFFFFFFFFFFUL,
  )
  assert_eq(
    @detmath.next_up(neg_inf).reinterpret_as_uint64(),
    0xFFEFFFFFFFFFFFFFUL,
  )
  assert_eq(
    @detmath.next_down(@detmath.next_up(1.2345)).reinterpret_as_uint64(),
    1.2345.reinterpret_as_uint64(),
  )
}

///|
test "outward-rounded interval arithmetic" {
  let a = @detmath.Interval::new(1.0, 2.0)
  let b = @detmath.Interval::new(3.0, 4.0)
  let sum = a.add(b)
  assert_true(sum.contains(4.0) && sum.contains(6.0))
  assert_true(sum.lo < 4.0 && sum.hi > 6.0)
  let diff = a.sub(b)
  assert_true(diff.contains(-3.0) && diff.contains(-1.0))
  let product = a.mul(b)
  assert_true(product.contains(3.0) && product.contains(8.0))
  let quotient = a.div(b)
  match quotient {
    Ok(value) => assert_true(value.contains(0.25) && value.contains(2.0 / 3.0))
    Err(_) => fail("non-zero divisor must not fail")
  }
  match a.div(@detmath.Interval::new(-1.0, 1.0)) {
    Ok(_) => fail("interval containing zero must be rejected")
    Err(@detmath.IntervalErrorDivisionByZero) => ()
    Err(_) => fail("unexpected interval error")
  }
  assert_true(@detmath.Interval::new(1.0, 1.0).width() == 0.0)
  assert_true(@detmath.Interval::new(1.0, 3.0).midpoint() == 2.0)
}

///|
test "interval transcendental enclosures contain endpoints and references" {
  let exp_interval = @detmath.Interval::new(-1.0, 1.0).exp()
  assert_true(exp_interval.contains(@detmath.det_exp(-1.0)))
  assert_true(exp_interval.contains(@detmath.det_exp(1.0)))
  assert_true(exp_interval.contains(0.36787944117144233))
  assert_true(exp_interval.contains(2.718281828459045))
  let log_interval = @detmath.Interval::new(0.5, 2.0).log()
  match log_interval {
    Ok(value) => {
      assert_true(value.contains(-0.6931471805599453))
      assert_true(value.contains(0.0))
      assert_true(value.contains(0.6931471805599453))
    }
    Err(_) => fail("positive interval logarithm must succeed")
  }
  match @detmath.Interval::new(-1.0, 1.0).log() {
    Ok(_) => fail("non-positive interval logarithm must fail")
    Err(@detmath.IntervalErrorDomain) => ()
    Err(_) => fail("unexpected interval error")
  }
  let sqrt_interval = @detmath.Interval::new(0.25, 4.0).sqrt()
  match sqrt_interval {
    Ok(value) => assert_true(value.contains(0.5) && value.contains(2.0))
    Err(_) => fail("non-negative interval square root must succeed")
  }
  match @detmath.Interval::new(-1.0, 4.0).sqrt() {
    Ok(_) => fail("negative interval square root must fail")
    Err(@detmath.IntervalErrorDomain) => ()
    Err(_) => fail("unexpected interval error")
  }
}

///|
test "approximation error descriptor" {
  let bound = @detmath.ApproxError::new(1.0e-12, 0.0)
  assert_true(bound.contains(1.0, 1.0 + 5.0e-13))
  assert_true(!bound.contains(1.0, 1.0 + 2.0e-12))
  assert_true(
    @detmath.exp_error_bound(1.0).contains(
      2.718281828459045,
      @detmath.det_exp(1.0),
    ),
  )
  assert_true(
    @detmath.log_error_bound(2.0).contains(
      0.6931471805599453,
      @detmath.det_log(2.0),
    ),
  )
  assert_true(
    @detmath.sqrt_error_bound(2.0).contains(
      1.4142135623730951,
      @detmath.det_sqrt(2.0),
    ),
  )
}

///|
test "finite and infinite classification" {
  assert_true(@detmath.det_is_finite(0.0))
  assert_true(@detmath.det_is_finite(-1.0e300))
  assert_true(
    !@detmath.det_is_finite(0x7FF0000000000000UL.reinterpret_as_double()),
  )
  assert_true(
    @detmath.det_is_infinite(0xFFF0000000000000UL.reinterpret_as_double()),
  )
  let nan = 0x7FF8000000000000UL.reinterpret_as_double()
  assert_true(@detmath.det_is_nan(nan))
  assert_true(!@detmath.det_is_finite(nan))
  assert_true(!@detmath.det_is_infinite(nan))
}
