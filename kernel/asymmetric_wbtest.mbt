///|
fn wb_accept(r : Result[Bool, KernelError]) -> Bool raise {
  match r {
    Ok(value) => value
    Err(_) => fail("expected a successful acceptance decision")
  }
}

///|
test "asymmetric acceptance helper handles density ratios and special values" {
  assert_true(!wb_accept(asymmetric_mh_accept(0.0, 0.0, -1.0, -2.0, 0.5)))
  assert_true(wb_accept(asymmetric_mh_accept(0.0, 0.0, -1.0, -2.0, 0.3)))
  assert_true(wb_accept(asymmetric_mh_accept(0.0, 0.0, -2.0, -1.0, 0.99)))
  assert_true(wb_accept(asymmetric_mh_accept(0.0, 5.0, -1.0, -2.0, 0.99)))
  assert_true(
    !wb_accept(asymmetric_mh_accept(0.0, 0.0, 0.0, asymmetric_neg_inf(), 0.0)),
  )
  assert_true(
    !wb_accept(asymmetric_mh_accept(0.0, 0.0, asymmetric_neg_inf(), 0.0, 0.0)),
  )
  assert_true(
    !wb_accept(
      asymmetric_mh_accept(
        asymmetric_neg_inf(),
        asymmetric_neg_inf(),
        -1.0,
        -2.0,
        0.0,
      ),
    ),
  )
  assert_true(
    wb_accept(asymmetric_mh_accept(asymmetric_neg_inf(), 0.0, -1.0, -2.0, 0.99)),
  )
  assert_true(
    !wb_accept(asymmetric_mh_accept(0.0, asymmetric_neg_inf(), -1.0, -2.0, 0.0)),
  )
  match asymmetric_mh_accept(0.0, 0.0, asymmetric_nan(), -1.0, 0.5) {
    Err(KernelErrorInvalidProposalDensity) => ()
    _ => fail("NaN forward density must be rejected as an error")
  }
  match asymmetric_mh_accept(0.0, 0.0, -1.0, asymmetric_nan(), 0.5) {
    Err(KernelErrorInvalidProposalDensity) => ()
    _ => fail("NaN reverse density must be rejected as an error")
  }
  match
    asymmetric_mh_accept(
      0.0,
      0.0,
      0x7FF0000000000000UL.reinterpret_as_double(),
      -1.0,
      0.5,
    ) {
    Err(KernelErrorInvalidProposalDensity) => ()
    _ => fail("+infinity density must be rejected as an error")
  }
}
