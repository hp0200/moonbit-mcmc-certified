///|
/// Root package entry point.
///
/// The M0 implementation lives in the focused sub-packages (`rng`, `detmath`,
/// `chain`, `kernel`, `diag`, `experiment`). This package exposes project
/// metadata and smoke-test entry points without creating a dependency cycle.
pub fn version() -> String {
  "0.1.0"
}

///|
pub fn project_name() -> String {
  "moonbit-mcmc-certified"
}
