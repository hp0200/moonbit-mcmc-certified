///|
/// CLI wrapper around the parity fixture evaluator.
///
/// Usage: `moon run tools/parity_check -- tools/reference_fixture.json`
fn main {
  let args = @env.args()
  let path = if args.length() > 1 {
    args[1]
  } else {
    "tools/reference_fixture.json"
  }
  let report = if !@fs.exists(path) {
    @parity.parity_missing_fixture(path)
  } else {
    let text = @fs.read_text(path) catch { _ => "" }
    if text == "" {
      @parity.parity_missing_fixture(path)
    } else {
      @parity.evaluate_fixture(text)
    }
  }
  println(report.summary())
  match report.status() {
    @parity.ParityFailed | @parity.ParityInvalid => @env.exit(1)
    @parity.ParityPassed | @parity.ParitySkipped => ()
  }
}
