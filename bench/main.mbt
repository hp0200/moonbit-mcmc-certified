///|
/// Cross-backend benchmark entry for the existing deterministic mixed
/// precision suite. It reuses `experiment.run_mixed_precision_record` and only
/// measures wall-clock time; it does not change sampling, serialization, or
/// golden hashes.

///|
fn bench_parse_repeats(args : Array[String]) -> Int32 {
  if args.length() == 0 {
    return 20
  }
  let text = args[args.length() - 1]
  if text.length() == 0 {
    return 20
  }
  let mut value = 0
  for c in text {
    let code = c.to_int()
    if code < 48 || code > 57 {
      return 20
    }
    if value > 100000 {
      return -1
    }
    value = value * 10 + (code - 48)
  }
  if value <= 0 {
    -1
  } else {
    value
  }
}

///|
fn bench_print_record(
  record : @experiment.MixedPrecisionRecord,
  repeats : Int32,
  elapsed_ms : UInt64,
) -> Unit {
  let config = record.config()
  println(
    "BENCH model=\{config.model().label()} precision=\{config.precision().label()} seed=\{config.seed()} n_chains=\{config.n_chains()} n_steps=\{config.n_steps()} burn_in=\{config.burn_in()} repeats=\{repeats} elapsed_ms=\{elapsed_ms} chain_hash=\{record.chain_hash()} acceptance_rate=\{record.acceptance_rate()} diagnostic_status=\{record.underlying_overall_status()} diagnostic_hash=\{record.diagnostic_hash()} certificate_status=\{record.overall_certificate_status()} certificate_reason=\{record.overall_certificate_reason()}",
  )
}

///|
fn main {
  let args = @env.args()
  let repeats = bench_parse_repeats(args)
  if repeats <= 0 {
    println(
      "usage: moon run --release --target <wasm|wasm-gc|js|native> bench [-- <repeats>] (repeats must be positive)",
    )
    @env.exit(1)
  }
  let configs = @experiment.mixed_precision_suite_configs()
  println(
    "BENCHMARK suite=mixed_precision configs=\{configs.length()} repeats=\{repeats} clock=env.now_ms timing=wall_clock",
  )
  for config in configs {
    let start = @env.now()
    let mut baseline : @experiment.MixedPrecisionRecord? = None
    let mut failed = false
    for _ in 0..<repeats {
      match @experiment.run_mixed_precision_record(config) {
        Err(_) => {
          failed = true
          break
        }
        Ok(record) =>
          match baseline {
            None => baseline = Some(record)
            Some(first) =>
              if record.chain_hash() != first.chain_hash() ||
                record.diagnostic_hash() != first.diagnostic_hash() ||
                record.acceptance_rate().reinterpret_as_uint64() !=
                first.acceptance_rate().reinterpret_as_uint64() {
                failed = true
                break
              }
          }
      }
    }
    let elapsed_ms = @env.now() - start
    if failed {
      println("BENCH failed to execute mixed-precision benchmark config")
      @env.exit(1)
    }
    match baseline {
      Some(record) => bench_print_record(record, repeats, elapsed_ms)
      None => {
        println("BENCH produced no benchmark record")
        @env.exit(1)
      }
    }
  }
}
