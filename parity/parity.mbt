///|
/// Parser and evaluator for the Python reference parity fixture.
///
/// The parity check separates exact comparisons (integers, hashes, canonical
/// bytes, bit patterns) from tolerance comparisons (detmath approximations and
/// statistical diagnostics). It is a reference-implementation comparison, not
/// a formal proof.

///|
pub(all) enum ParityStatus {
  ParityPassed
  ParityFailed
  ParitySkipped
  ParityInvalid
}

///|
pub fn ParityStatus::label(self : ParityStatus) -> String {
  match self {
    ParityPassed => "passed"
    ParityFailed => "failed"
    ParitySkipped => "skipped"
    ParityInvalid => "invalid"
  }
}

///|
struct ParityDiffReport {
  status : ParityStatus
  exact_total : Int32
  exact_passed : Int32
  tolerance_total : Int32
  tolerance_passed : Int32
  max_abs_error : Double
  max_rel_error : Double
  failures : Array[String]
  skipped_reason : String?
}

///|
pub fn ParityDiffReport::status(self : ParityDiffReport) -> ParityStatus {
  self.status
}

///|
pub fn ParityDiffReport::exact_total(self : ParityDiffReport) -> Int32 {
  self.exact_total
}

///|
pub fn ParityDiffReport::exact_passed(self : ParityDiffReport) -> Int32 {
  self.exact_passed
}

///|
pub fn ParityDiffReport::tolerance_total(self : ParityDiffReport) -> Int32 {
  self.tolerance_total
}

///|
pub fn ParityDiffReport::tolerance_passed(self : ParityDiffReport) -> Int32 {
  self.tolerance_passed
}

///|
pub fn ParityDiffReport::max_abs_error(self : ParityDiffReport) -> Double {
  self.max_abs_error
}

///|
pub fn ParityDiffReport::max_rel_error(self : ParityDiffReport) -> Double {
  self.max_rel_error
}

///|
pub fn ParityDiffReport::failures(self : ParityDiffReport) -> Array[String] {
  self.failures
}

///|
pub fn ParityDiffReport::skipped_reason(self : ParityDiffReport) -> String? {
  self.skipped_reason
}

///|
pub fn ParityDiffReport::is_passed(self : ParityDiffReport) -> Bool {
  match self.status {
    ParityPassed => true
    _ => false
  }
}

///|
/// Structured text summary for CLI output and difference reports.
pub fn ParityDiffReport::summary(self : ParityDiffReport) -> String {
  let out = StringBuilder()
  out.write_string("status=\{self.status.label()}\n")
  out.write_string("exact=\{self.exact_passed}/\{self.exact_total}\n")
  out.write_string(
    "tolerance=\{self.tolerance_passed}/\{self.tolerance_total}\n",
  )
  out.write_string("max_abs_error=\{self.max_abs_error}\n")
  out.write_string("max_rel_error=\{self.max_rel_error}\n")
  out.write_string("failures=\{self.failures.length()}\n")
  for failure in self.failures {
    out.write_string("failure: \{failure}\n")
  }
  match self.skipped_reason {
    Some(reason) => out.write_string("skipped_reason=\{reason}\n")
    None => ()
  }
  out.to_string()
}

///|
priv struct ParityAccumulator {
  mut exact_total : Int32
  mut exact_passed : Int32
  mut tolerance_total : Int32
  mut tolerance_passed : Int32
  mut max_abs_error : Double
  mut max_rel_error : Double
  failures : Array[String]
}

///|
fn parity_accumulator() -> ParityAccumulator {
  {
    exact_total: 0,
    exact_passed: 0,
    tolerance_total: 0,
    tolerance_passed: 0,
    max_abs_error: 0.0,
    max_rel_error: 0.0,
    failures: [],
  }
}

///|
fn parity_exact(acc : ParityAccumulator, name : String, passed : Bool) -> Unit {
  acc.exact_total = acc.exact_total + 1
  if passed {
    acc.exact_passed = acc.exact_passed + 1
  } else {
    acc.failures.push("exact: \{name}")
  }
}

///|
fn parity_update_max(
  acc : ParityAccumulator,
  abs_error : Double,
  rel_error : Double,
) -> Unit {
  if @detmath.det_is_nan(abs_error) || @detmath.det_is_nan(rel_error) {
    return
  }
  if abs_error > acc.max_abs_error {
    acc.max_abs_error = abs_error
  }
  if rel_error > acc.max_rel_error {
    acc.max_rel_error = rel_error
  }
}

///|
fn parity_tolerance(
  acc : ParityAccumulator,
  name : String,
  actual : Double,
  expected : Double,
  abs_tol : Double,
  rel_tol : Double,
) -> Unit {
  acc.tolerance_total = acc.tolerance_total + 1
  let actual_nan = @detmath.det_is_nan(actual)
  let expected_nan = @detmath.det_is_nan(expected)
  if actual_nan || expected_nan {
    if actual_nan && expected_nan {
      acc.tolerance_passed = acc.tolerance_passed + 1
    } else {
      acc.failures.push("tolerance: \{name} (NaN mismatch)")
    }
    return
  }
  let actual_inf = @detmath.det_is_infinite(actual)
  let expected_inf = @detmath.det_is_infinite(expected)
  if actual_inf || expected_inf {
    if actual_inf && expected_inf && (actual > 0.0) == (expected > 0.0) {
      acc.tolerance_passed = acc.tolerance_passed + 1
    } else {
      acc.failures.push("tolerance: \{name} (infinity mismatch)")
    }
    return
  }
  let abs_error = @detmath.det_abs(actual - expected)
  let expected_abs = @detmath.det_abs(expected)
  let rel_error = if expected_abs == 0.0 {
    if abs_error == 0.0 {
      0.0
    } else {
      0x7FF0000000000000UL.reinterpret_as_double()
    }
  } else {
    abs_error / expected_abs
  }
  parity_update_max(acc, abs_error, rel_error)
  let limit = abs_tol + rel_tol * expected_abs
  if abs_error <= limit {
    acc.tolerance_passed = acc.tolerance_passed + 1
  } else {
    acc.failures.push("tolerance: \{name} abs_err=\{abs_error} limit=\{limit}")
  }
}

///|
fn parity_report(
  acc : ParityAccumulator,
  skipped_reason : String?,
) -> ParityDiffReport {
  let passed = acc.failures.length() == 0 &&
    acc.exact_passed == acc.exact_total &&
    acc.tolerance_passed == acc.tolerance_total &&
    acc.exact_total + acc.tolerance_total > 0
  let status = if passed {
    ParityPassed
  } else if acc.failures.length() == 0 &&
    acc.exact_total + acc.tolerance_total == 0 {
    ParityInvalid
  } else {
    ParityFailed
  }
  {
    status,
    exact_total: acc.exact_total,
    exact_passed: acc.exact_passed,
    tolerance_total: acc.tolerance_total,
    tolerance_passed: acc.tolerance_passed,
    max_abs_error: acc.max_abs_error,
    max_rel_error: acc.max_rel_error,
    failures: acc.failures,
    skipped_reason,
  }
}

///|
fn parity_invalid(message : String) -> ParityDiffReport {
  {
    status: ParityInvalid,
    exact_total: 0,
    exact_passed: 0,
    tolerance_total: 0,
    tolerance_passed: 0,
    max_abs_error: 0.0,
    max_rel_error: 0.0,
    failures: [message],
    skipped_reason: None,
  }
}

///|
/// Explicit skipped/dependency_missing report for a missing fixture file.
pub fn parity_missing_fixture(path : String) -> ParityDiffReport {
  {
    status: ParitySkipped,
    exact_total: 0,
    exact_passed: 0,
    tolerance_total: 0,
    tolerance_passed: 0,
    max_abs_error: 0.0,
    max_rel_error: 0.0,
    failures: [],
    skipped_reason: Some(
      "dependency_missing: fixture not found at \{path}; run python tools/gen_reference.py --output \{path}",
    ),
  }
}

///|
fn parity_hex_char(value : Int32) -> Char {
  let code = if value < 10 { 48 + value } else { 55 + value }
  code.unsafe_to_char()
}

///|
fn parity_bytes_to_hex(bytes : Bytes) -> String {
  let chars : Array[Char] = []
  for i in 0..<bytes.length() {
    let byte = bytes[i].to_uint().reinterpret_as_int()
    chars.push(parity_hex_char((byte >> 4) & 0xF))
    chars.push(parity_hex_char(byte & 0xF))
  }
  String::from_array(chars[:])
}

///|
fn parity_hex_u64_text(value : UInt64, width : Int32) -> String {
  let chars : Array[Char] = []
  for i in 0..<width {
    let shift = (width - 1 - i) * 4
    let nibble = ((value >> shift) & 0xFUL).to_int()
    chars.push(parity_hex_char(nibble))
  }
  String::from_array(chars[:])
}

///|
fn parity_parse_hex_u64(text : String) -> UInt64? {
  if text.length() == 0 || text.length() > 16 {
    return None
  }
  let mut value = 0UL
  for c in text {
    let code = c.to_int()
    let digit = if code >= 48 && code <= 57 {
      code - 48
    } else if code >= 65 && code <= 70 {
      code - 55
    } else if code >= 97 && code <= 102 {
      code - 87
    } else {
      return None
    }
    value = (value << 4) | digit.to_uint64()
  }
  Some(value)
}

///|
fn parity_double_from_hex(text : String) -> Double? {
  match parity_parse_hex_u64(text) {
    Some(bits) => Some(bits.reinterpret_as_double())
    None => None
  }
}

///|
fn parity_json_get_field(value : Json, key : String) -> Json? {
  match value {
    Object(map) => map.get(key)
    _ => None
  }
}

///|
fn parity_json_string(value : Json) -> String? {
  match value {
    String(text) => Some(text)
    _ => None
  }
}

///|
fn parity_json_number(value : Json) -> Double? {
  match value {
    Number(number, ..) => Some(number)
    _ => None
  }
}

///|
fn parity_json_int(value : Json) -> Int32? {
  match value {
    Number(number, ..) => Some(number.to_int())
    _ => None
  }
}

///|
fn parity_json_array(value : Json) -> Array[Json]? {
  match value {
    Array(items) => Some(items)
    _ => None
  }
}

///|
fn parity_apply_detmath(name : String, input : Double) -> Double? {
  if name == "det_exp" {
    Some(@detmath.det_exp(input))
  } else if name == "det_log" {
    Some(@detmath.det_log(input))
  } else if name == "det_sqrt" {
    Some(@detmath.det_sqrt(input))
  } else {
    None
  }
}

///|
fn parity_check_metric(
  acc : ParityAccumulator,
  name : String,
  actual : Double,
  metric : Json,
) -> Unit {
  let kind = match parity_json_get_field(metric, "kind") {
    Some(value) =>
      match parity_json_string(value) {
        Some(text) => text
        None => ""
      }
    None => ""
  }
  let bits = match parity_json_get_field(metric, "bits") {
    Some(value) =>
      match parity_json_string(value) {
        Some(text) => text
        None => ""
      }
    None => ""
  }
  let expected = match parity_double_from_hex(bits) {
    Some(value) => value
    None => {
      parity_exact(acc, "\{name}.bits_parse", false)
      return
    }
  }
  if kind == "finite" {
    // Tolerance comparison is applied by the caller with declared tolerances.
  } else if kind == "nan" {
    parity_exact(acc, name, @detmath.det_is_nan(actual))
  } else if kind == "pos_inf" {
    parity_exact(acc, name, @detmath.det_is_infinite(actual) && actual > 0.0)
  } else if kind == "neg_inf" {
    parity_exact(acc, name, @detmath.det_is_infinite(actual) && actual < 0.0)
  } else {
    parity_exact(acc, "\{name}.kind_parse", false)
  }
  ignore(expected)
}

///|
fn parity_check_metric_tolerance(
  acc : ParityAccumulator,
  name : String,
  actual : Double,
  metric : Json,
  abs_tol : Double,
  rel_tol : Double,
) -> Unit {
  let kind = match parity_json_get_field(metric, "kind") {
    Some(value) =>
      match parity_json_string(value) {
        Some(text) => text
        None => ""
      }
    None => ""
  }
  if kind != "finite" {
    parity_check_metric(acc, name, actual, metric)
    return
  }
  let bits = match parity_json_get_field(metric, "bits") {
    Some(value) =>
      match parity_json_string(value) {
        Some(text) => text
        None => ""
      }
    None => ""
  }
  let expected = match parity_double_from_hex(bits) {
    Some(value) => value
    None => {
      parity_exact(acc, "\{name}.bits_parse", false)
      return
    }
  }
  parity_tolerance(acc, name, actual, expected, abs_tol, rel_tol)
}

///|
fn parity_eval_rng(acc : ParityAccumulator, rng_json : Json) -> Bool {
  let splitmix = match parity_json_get_field(rng_json, "splitmix64") {
    Some(value) =>
      match parity_json_array(value) {
        Some(items) => items
        None => return false
      }
    None => return false
  }
  for i in 0..<splitmix.length() {
    let entry = splitmix[i]
    let input_hex = match parity_json_get_field(entry, "input") {
      Some(value) =>
        match parity_json_string(value) {
          Some(text) => text
          None => return false
        }
      None => return false
    }
    let output_hex = match parity_json_get_field(entry, "output") {
      Some(value) =>
        match parity_json_string(value) {
          Some(text) => text
          None => return false
        }
      None => return false
    }
    let input = match parity_parse_hex_u64(input_hex) {
      Some(value) => value
      None => return false
    }
    let actual = parity_hex_u64_text(@rng.splitmix64(input), 16)
    parity_exact(acc, "rng.splitmix64[\{i}]", actual == output_hex)
  }
  let xoshiro = match
    parity_json_get_field(rng_json, "xoshiro256starstar_seed0") {
    Some(value) => value
    None => return false
  }
  let seed_hex = match parity_json_get_field(xoshiro, "seed") {
    Some(value) =>
      match parity_json_string(value) {
        Some(text) => text
        None => return false
      }
    None => return false
  }
  let seed = match parity_parse_hex_u64(seed_hex) {
    Some(value) => value
    None => return false
  }
  let outputs = match parity_json_get_field(xoshiro, "outputs") {
    Some(value) =>
      match parity_json_array(value) {
        Some(items) => items
        None => return false
      }
    None => return false
  }
  let rng = @rng.Rng::from_seed(seed)
  for i in 0..<outputs.length() {
    let expected = match parity_json_string(outputs[i]) {
      Some(text) => text
      None => return false
    }
    let actual = parity_hex_u64_text(rng.next_u64(), 16)
    parity_exact(acc, "rng.xoshiro256starstar.output[\{i}]", actual == expected)
  }
  let state_hash_expected = match
    parity_json_get_field(xoshiro, "state_hash_after_outputs") {
    Some(value) =>
      match parity_json_string(value) {
        Some(text) => text
        None => return false
      }
    None => return false
  }
  parity_exact(
    acc,
    "rng.xoshiro256starstar.state_hash",
    parity_hex_u64_text(rng.state_hash(), 16) == state_hash_expected,
  )
  let output_hash_expected = match
    parity_json_get_field(xoshiro, "output_hash_16") {
    Some(value) =>
      match parity_json_string(value) {
        Some(text) => text
        None => return false
      }
    None => return false
  }
  let fresh = @rng.Rng::from_seed(seed)
  parity_exact(
    acc,
    "rng.xoshiro256starstar.output_hash_16",
    parity_hex_u64_text(fresh.output_hash(16), 16) == output_hash_expected,
  )
  let uniform_bits = match
    parity_json_get_field(rng_json, "uniform_open01_seed42_bits") {
    Some(value) =>
      match parity_json_array(value) {
        Some(items) => items
        None => return false
      }
    None => return false
  }
  let uniform_rng = @rng.Rng::from_seed(42UL)
  for i in 0..<uniform_bits.length() {
    let expected = match parity_json_string(uniform_bits[i]) {
      Some(text) => text
      None => return false
    }
    let actual_bits = uniform_rng.uniform_open01().reinterpret_as_uint64()
    parity_exact(
      acc,
      "rng.uniform_open01[\{i}]",
      parity_hex_u64_text(actual_bits, 16) == expected,
    )
  }
  let bounded = match parity_json_get_field(rng_json, "next_below_17_seed42") {
    Some(value) =>
      match parity_json_array(value) {
        Some(items) => items
        None => return false
      }
    None => return false
  }
  let bounded_rng = @rng.Rng::from_seed(42UL)
  for i in 0..<bounded.length() {
    let expected = match parity_json_int(bounded[i]) {
      Some(value) => value
      None => return false
    }
    parity_exact(
      acc,
      "rng.next_below_17[\{i}]",
      bounded_rng.next_below(17) == expected,
    )
  }
  true
}

///|
fn parity_eval_detmath_entries(
  acc : ParityAccumulator,
  entries : Array[Json],
) -> Bool {
  for i in 0..<entries.length() {
    let entry = entries[i]
    let func_name = match parity_json_get_field(entry, "function") {
      Some(value) =>
        match parity_json_string(value) {
          Some(text) => text
          None => return false
        }
      None => return false
    }
    let input_bits = match parity_json_get_field(entry, "input_bits") {
      Some(value) =>
        match parity_json_string(value) {
          Some(text) => text
          None => return false
        }
      None => return false
    }
    let input = match parity_double_from_hex(input_bits) {
      Some(value) => value
      None => return false
    }
    let actual = match parity_apply_detmath(func_name, input) {
      Some(value) => value
      None => {
        parity_exact(acc, "detmath[\{i}].function", false)
        continue
      }
    }
    let abs_tol = match parity_json_get_field(entry, "abs_tol") {
      Some(value) =>
        match parity_json_number(value) {
          Some(number) => number
          None => return false
        }
      None => return false
    }
    let rel_tol = match parity_json_get_field(entry, "rel_tol") {
      Some(value) =>
        match parity_json_number(value) {
          Some(number) => number
          None => return false
        }
      None => return false
    }
    let reference_math = match parity_json_get_field(entry, "reference_math") {
      Some(value) => value
      None => return false
    }
    parity_check_metric_tolerance(
      acc,
      "\{func_name}[\{i}]/math",
      actual,
      reference_math,
      abs_tol,
      rel_tol,
    )
    match parity_json_get_field(entry, "reference_numpy") {
      Some(reference_numpy) =>
        match reference_numpy {
          Null => ()
          _ =>
            parity_check_metric_tolerance(
              acc,
              "\{func_name}[\{i}]/numpy",
              actual,
              reference_numpy,
              abs_tol,
              rel_tol,
            )
        }
      None => ()
    }
    match parity_json_get_field(entry, "reference_scipy") {
      Some(reference_scipy) =>
        match reference_scipy {
          Null => ()
          _ =>
            parity_check_metric_tolerance(
              acc,
              "\{func_name}[\{i}]/scipy",
              actual,
              reference_scipy,
              abs_tol,
              rel_tol,
            )
        }
      None => ()
    }
  }
  true
}

///|
fn parity_check_special(
  acc : ParityAccumulator,
  name : String,
  actual : Double,
  kind : String,
) -> Unit {
  if kind == "nan" {
    parity_exact(acc, name, @detmath.det_is_nan(actual))
  } else if kind == "pos_inf" {
    parity_exact(acc, name, @detmath.det_is_infinite(actual) && actual > 0.0)
  } else if kind == "neg_inf" {
    parity_exact(acc, name, @detmath.det_is_infinite(actual) && actual < 0.0)
  } else if kind == "zero" {
    parity_exact(
      acc,
      name,
      actual == 0.0 && actual.reinterpret_as_uint64() == 0x0000000000000000UL,
    )
  } else if kind == "preserve_positive_zero" {
    parity_exact(
      acc,
      name,
      actual.reinterpret_as_uint64() == 0x0000000000000000UL,
    )
  } else if kind == "preserve_negative_zero" {
    parity_exact(
      acc,
      name,
      actual.reinterpret_as_uint64() == 0x8000000000000000UL,
    )
  } else {
    parity_exact(acc, "\{name}.kind_parse", false)
  }
}

///|
fn parity_eval_detmath_special(
  acc : ParityAccumulator,
  entries : Array[Json],
) -> Bool {
  for i in 0..<entries.length() {
    let entry = entries[i]
    let func_name = match parity_json_get_field(entry, "function") {
      Some(value) =>
        match parity_json_string(value) {
          Some(text) => text
          None => return false
        }
      None => return false
    }
    let input_bits = match parity_json_get_field(entry, "input_bits") {
      Some(value) =>
        match parity_json_string(value) {
          Some(text) => text
          None => return false
        }
      None => return false
    }
    let input = match parity_double_from_hex(input_bits) {
      Some(value) => value
      None => return false
    }
    let actual = match parity_apply_detmath(func_name, input) {
      Some(value) => value
      None => {
        parity_exact(acc, "detmath_special[\{i}].function", false)
        continue
      }
    }
    let expected_kind = match parity_json_get_field(entry, "expected_kind") {
      Some(value) =>
        match parity_json_string(value) {
          Some(text) => text
          None => return false
        }
      None => return false
    }
    parity_check_special(
      acc,
      "detmath_special[\{i}]:\{func_name}",
      actual,
      expected_kind,
    )
  }
  true
}

///|
fn parity_eval_diagnostics_reference(
  acc : ParityAccumulator,
  prefix : String,
  report : @diag.DiagnosticReport,
  reference : Json,
  abs_tol : Double,
  rel_tol : Double,
) -> Bool {
  let overall = match parity_json_get_field(reference, "overall_status") {
    Some(value) =>
      match parity_json_string(value) {
        Some(text) => text
        None => return false
      }
    None => return false
  }
  parity_exact(
    acc,
    "\{prefix}.overall_status",
    report.overall_status().label() == overall,
  )
  let params = match parity_json_get_field(reference, "params") {
    Some(value) =>
      match parity_json_array(value) {
        Some(items) => items
        None => return false
      }
    None => return false
  }
  if params.length() != report.n_params() {
    parity_exact(acc, "\{prefix}.params_length", false)
    return true
  }
  for i in 0..<params.length() {
    let param = params[i]
    let status = match parity_json_get_field(param, "status") {
      Some(value) =>
        match parity_json_string(value) {
          Some(text) => text
          None => return false
        }
      None => return false
    }
    parity_exact(
      acc,
      "\{prefix}.param[\{i}].status",
      report.status(i).label() == status,
    )
    let r_hat = match parity_json_get_field(param, "r_hat") {
      Some(value) => value
      None => return false
    }
    parity_check_metric_tolerance(
      acc,
      "\{prefix}.param[\{i}].r_hat",
      report.r_hat(i),
      r_hat,
      abs_tol,
      rel_tol,
    )
    let ess = match parity_json_get_field(param, "ess") {
      Some(value) => value
      None => return false
    }
    parity_check_metric_tolerance(
      acc,
      "\{prefix}.param[\{i}].ess",
      report.ess(i),
      ess,
      abs_tol,
      rel_tol,
    )
    let mcse = match parity_json_get_field(param, "mcse") {
      Some(value) => value
      None => return false
    }
    parity_check_metric_tolerance(
      acc,
      "\{prefix}.param[\{i}].mcse",
      report.mcse(i),
      mcse,
      abs_tol,
      rel_tol,
    )
  }
  true
}

///|
fn parity_eval_arviz_reference(
  acc : ParityAccumulator,
  prefix : String,
  report : @diag.DiagnosticReport,
  reference : Json,
  abs_tol : Double,
  rel_tol : Double,
) -> Bool {
  let r_hat_json = match parity_json_get_field(reference, "r_hat") {
    Some(value) =>
      match parity_json_array(value) {
        Some(items) => items
        None => return false
      }
    None => return false
  }
  if r_hat_json.length() != report.n_params() {
    parity_exact(acc, "\{prefix}.params_length", false)
    return true
  }
  for i in 0..<r_hat_json.length() {
    parity_check_metric_tolerance(
      acc,
      "\{prefix}.param[\{i}].r_hat",
      report.r_hat(i),
      r_hat_json[i],
      abs_tol,
      rel_tol,
    )
  }
  true
}

///|
fn parity_eval_diagnostics_cases(
  acc : ParityAccumulator,
  cases : Array[Json],
  abs_tol : Double,
  rel_tol : Double,
) -> Bool {
  for case_index in 0..<cases.length() {
    let case = cases[case_index]
    let name = match parity_json_get_field(case, "name") {
      Some(value) =>
        match parity_json_string(value) {
          Some(text) => text
          None => return false
        }
      None => return false
    }
    let n_chains = match parity_json_get_field(case, "n_chains") {
      Some(value) =>
        match parity_json_int(value) {
          Some(number) => number
          None => return false
        }
      None => return false
    }
    let n_steps = match parity_json_get_field(case, "n_steps") {
      Some(value) =>
        match parity_json_int(value) {
          Some(number) => number
          None => return false
        }
      None => return false
    }
    let n_params = match parity_json_get_field(case, "n_params") {
      Some(value) =>
        match parity_json_int(value) {
          Some(number) => number
          None => return false
        }
      None => return false
    }
    let seed_hex = match parity_json_get_field(case, "seed") {
      Some(value) =>
        match parity_json_string(value) {
          Some(text) => text
          None => return false
        }
      None => return false
    }
    let seed = match parity_parse_hex_u64(seed_hex) {
      Some(value) => value
      None => return false
    }
    let model_name = match parity_json_get_field(case, "model_name") {
      Some(value) =>
        match parity_json_string(value) {
          Some(text) => text
          None => return false
        }
      None => return false
    }
    let kernel_name = match parity_json_get_field(case, "kernel_name") {
      Some(value) =>
        match parity_json_string(value) {
          Some(text) => text
          None => return false
        }
      None => return false
    }
    let data_json = match parity_json_get_field(case, "data_bits") {
      Some(value) =>
        match parity_json_array(value) {
          Some(items) => items
          None => return false
        }
      None => return false
    }
    let total = n_chains * n_steps * n_params
    if data_json.length() != total {
      parity_exact(acc, "\{name}.data_length", false)
      continue
    }
    let values = FixedArray::make(total, 0.0)
    for i in 0..<total {
      let bits = match parity_json_string(data_json[i]) {
        Some(text) => text
        None => return false
      }
      values[i] = match parity_double_from_hex(bits) {
        Some(value) => value
        None => return false
      }
    }
    let metadata = @chain.ChainMetadata::new(seed, model_name, kernel_name)
    let chains = match
      @chain.Chains::new(n_chains, n_steps, n_params, values, metadata) {
      Some(value) => value
      None => {
        parity_exact(acc, "\{name}.chains_construct", false)
        continue
      }
    }
    let expected_bytes = match
      parity_json_get_field(case, "canonical_bytes_hex") {
      Some(value) =>
        match parity_json_string(value) {
          Some(text) => text
          None => return false
        }
      None => return false
    }
    parity_exact(
      acc,
      "\{name}.canonical_bytes",
      parity_bytes_to_hex(chains.to_bytes()) == expected_bytes,
    )
    let expected_chain_hash = match parity_json_get_field(case, "chain_hash") {
      Some(value) =>
        match parity_json_string(value) {
          Some(text) => text
          None => return false
        }
      None => return false
    }
    parity_exact(
      acc,
      "\{name}.chain_hash",
      parity_hex_u64_text(chains.hash(), 16) == expected_chain_hash,
    )
    let report = @diag.diagnose(chains)
    let reference_stdlib = match
      parity_json_get_field(case, "reference_stdlib") {
      Some(value) => value
      None => return false
    }
    if !parity_eval_diagnostics_reference(
        acc,
        "\{name}.stdlib",
        report,
        reference_stdlib,
        abs_tol,
        rel_tol,
      ) {
      return false
    }
    match parity_json_get_field(case, "reference_numpy") {
      Some(reference_numpy) =>
        match reference_numpy {
          Null => ()
          _ =>
            if !parity_eval_diagnostics_reference(
                acc,
                "\{name}.numpy",
                report,
                reference_numpy,
                abs_tol,
                rel_tol,
              ) {
              return false
            }
        }
      None => ()
    }
    match parity_json_get_field(case, "reference_arviz") {
      Some(reference_arviz) =>
        match reference_arviz {
          Null => ()
          _ =>
            if !parity_eval_arviz_reference(
                acc,
                "\{name}.arviz",
                report,
                reference_arviz,
                abs_tol,
                rel_tol,
              ) {
              return false
            }
        }
      None => ()
    }
  }
  true
}

///|
/// Parse and evaluate a parity fixture. Returns a structured difference
/// report; malformed or unsupported fixtures return `ParityInvalid`.
pub fn evaluate_fixture(text : String) -> ParityDiffReport {
  let parsed = @json.parse(text) catch {
    _ => return parity_invalid("invalid_fixture: json parse error")
  }
  let version = match parity_json_get_field(parsed, "format_version") {
    Some(value) =>
      match parity_json_int(value) {
        Some(number) => number
        None => return parity_invalid("invalid_fixture: bad format_version")
      }
    None => return parity_invalid("invalid_fixture: missing format_version")
  }
  if version != 1 {
    return parity_invalid("unsupported_fixture_version: \{version}")
  }
  let rng_json = match parity_json_get_field(parsed, "rng") {
    Some(value) => value
    None => return parity_invalid("invalid_fixture: missing rng")
  }
  let detmath_json = match parity_json_get_field(parsed, "detmath") {
    Some(value) =>
      match parity_json_array(value) {
        Some(items) => items
        None => return parity_invalid("invalid_fixture: bad detmath")
      }
    None => return parity_invalid("invalid_fixture: missing detmath")
  }
  let special_json = match parity_json_get_field(parsed, "detmath_special") {
    Some(value) =>
      match parity_json_array(value) {
        Some(items) => items
        None => return parity_invalid("invalid_fixture: bad detmath_special")
      }
    None => return parity_invalid("invalid_fixture: missing detmath_special")
  }
  let diagnostics_json = match
    parity_json_get_field(parsed, "diagnostics_cases") {
    Some(value) =>
      match parity_json_array(value) {
        Some(items) => items
        None => return parity_invalid("invalid_fixture: bad diagnostics_cases")
      }
    None => return parity_invalid("invalid_fixture: missing diagnostics_cases")
  }
  let diagnostics_tolerances = match
    parity_json_get_field(parsed, "diagnostics_tolerances") {
    Some(value) => value
    None =>
      return parity_invalid("invalid_fixture: missing diagnostics_tolerances")
  }
  let abs_tol = match parity_json_get_field(diagnostics_tolerances, "abs") {
    Some(value) =>
      match parity_json_number(value) {
        Some(number) => number
        None =>
          return parity_invalid(
            "invalid_fixture: bad diagnostics abs tolerance",
          )
      }
    None =>
      return parity_invalid(
        "invalid_fixture: missing diagnostics abs tolerance",
      )
  }
  let rel_tol = match parity_json_get_field(diagnostics_tolerances, "rel") {
    Some(value) =>
      match parity_json_number(value) {
        Some(number) => number
        None =>
          return parity_invalid(
            "invalid_fixture: bad diagnostics rel tolerance",
          )
      }
    None =>
      return parity_invalid(
        "invalid_fixture: missing diagnostics rel tolerance",
      )
  }
  let acc = parity_accumulator()
  if !parity_eval_rng(acc, rng_json) {
    return parity_invalid("invalid_fixture: malformed rng section")
  }
  if !parity_eval_detmath_entries(acc, detmath_json) {
    return parity_invalid("invalid_fixture: malformed detmath section")
  }
  if !parity_eval_detmath_special(acc, special_json) {
    return parity_invalid("invalid_fixture: malformed detmath_special section")
  }
  if !parity_eval_diagnostics_cases(acc, diagnostics_json, abs_tol, rel_tol) {
    return parity_invalid("invalid_fixture: malformed diagnostics section")
  }
  parity_report(acc, None)
}
