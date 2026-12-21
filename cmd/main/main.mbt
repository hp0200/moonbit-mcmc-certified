///|
/// Minimal M0 demo. Run with `moon run cmd/main` from the repository root.
/// Run the mixed-precision experiment suite with `moon run cmd/main -- experiment`.
fn main {
  let args = @env.args()
  if args.length() > 1 && args[1] == "experiment" {
    match @experiment.mixed_precision_suite_text() {
      Ok(text) => println(text)
      Err(_) => println("mixed-precision experiment failed")
    }
    return
  }
  match @experiment.run_gaussian_mh(2026UL, 8, 2000, 300) {
    Ok(result) =>
      println(
        "gaussian-2d: trusted=\{result.is_trusted()} status=\{result.report().overall_status().label()} chain_hash=\{result.chain_hash()} diagnostic_hash=\{result.diagnostic_hash()}",
      )
    Err(_) => println("gaussian-2d: experiment failed")
  }
  match @experiment.run_ising_gibbs(4242UL, 8, 1600, 300, 6, 0.3) {
    Ok(result) =>
      println(
        "ising-2d: trusted=\{result.is_trusted()} status=\{result.report().overall_status().label()} chain_hash=\{result.chain_hash()} diagnostic_hash=\{result.diagnostic_hash()}",
      )
    Err(_) => println("ising-2d: experiment failed")
  }
}
