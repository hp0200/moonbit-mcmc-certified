///|
/// Executable integer skeleton models with proof contracts. These functions
/// mirror the integer formulas and validation predicates used by `chain`,
/// `rng`, and `sandbox`, without changing their public runtime behavior.

///|
pub fn chain_offset_model(
  chain : Int32,
  step : Int32,
  param : Int32,
  n_chains : Int32,
  n_steps : Int32,
  n_params : Int32,
) -> Int32 where {
  proof_require: dimensions_positive(n_chains, n_steps, n_params),
  proof_require: chain_index_in_bounds(
    chain, step, param, n_chains, n_steps, n_params,
  ),
  proof_ensure: result => {
    chain_offset_invariant(
      chain, step, param, n_chains, n_steps, n_params, result,
    )
  },
} {
  let offset = (chain * n_steps + step) * n_params + param
  proof_assert 0 <= offset
  offset
}

///|
pub fn serialized_dimensions_valid_model(
  n_chains : Int32,
  n_steps : Int32,
  n_params : Int32,
) -> Bool where {
  proof_ensure: result => {
    result == dimensions_positive(n_chains, n_steps, n_params)
  },
} {
  n_chains > 0 && n_steps > 0 && n_params > 0
}

///|
pub fn serialized_payload_bytes_model(
  n_chains : Int32,
  n_steps : Int32,
  n_params : Int32,
) -> Int64 where {
  proof_axiomatized: true,
  proof_reasoning: "The current proof lowering does not support Int32-to-Int64 conversion; the exact product relation is a trusted surface and is covered by runtime tests. The lowered contract retains positivity and 8-byte alignment.",
  proof_require: dimensions_positive(n_chains, n_steps, n_params),
  proof_ensure: result => {
    serialized_payload_bytes_post(n_chains, n_steps, n_params, result)
  },
} {
  let total = n_chains.to_int64() * n_steps.to_int64() * n_params.to_int64()
  proof_assert 0L < total
  total * 8L
}

///|
pub fn dimensions_positive_loop_model(
  n0 : Int32,
  n1 : Int32,
  n2 : Int32,
) -> Bool where {
  proof_axiomatized: true,
  proof_reasoning: "FixedArray::from_array is not accepted in contracted function bodies by the current proof lowering; the loop implementation remains executable and tested, while this model contract is a trusted surface.",
  proof_ensure: result => result == dimensions_positive(n0, n1, n2),
} {
  let dims = FixedArray::from_array([n0, n1, n2])
  let mut ok = true
  for i = 0; i < dims.length(); i = i + 1 {
    if dims[i] <= 0 {
      ok = false
    }
  } where {
    proof_invariant: 0 <= i,
    proof_invariant: i <= dims.length(),
  }
  ok
}

///|
pub fn next_below_range_model(
  value : Int32,
  upper_bound : Int32,
) -> Int32 where {
  proof_require: next_below_pre(upper_bound),
  proof_require: 0 <= value,
  proof_ensure: result => next_below_post(upper_bound, result),
} {
  value % upper_bound
}

///|
/// Trusted surface: the current proof pipeline reasons about mathematical
/// integers and does not model `UInt64` modulo/conversion or RNG rejection
/// loop behavior. The contract is recorded as an explicit axiom rather than
/// claimed as discharged.
pub fn rejection_sample_model(
  value : UInt64,
  upper_bound : Int32,
) -> Int32 where {
  proof_axiomatized: true,
  proof_require: next_below_pre(upper_bound),
  proof_require: next_below_value_accepted(value, upper_bound),
  proof_ensure: result => next_below_post(upper_bound, result),
  proof_reasoning: "UInt64 modulo/conversion and rejection-sampling draws are outside the current integer proof model and remain a trusted surface.",
} {
  (value % upper_bound.to_uint64()).to_int()
}

///|
pub fn sandbox_dimension_valid_model(
  dimension : Int32,
) -> Bool where {
  proof_ensure: result => result == sandbox_dimension_positive(dimension),
} {
  dimension > 0
}

///|
pub fn sandbox_quota_valid_model(
  max_chains : Int32,
  max_steps : Int32,
  max_total_samples : Int32,
  max_output_bytes : Int32,
) -> Bool where {
  proof_ensure: result => {
    result ==
    sandbox_quota_positive(
      max_chains, max_steps, max_total_samples, max_output_bytes,
    )
  },
} {
  max_chains > 0 &&
  max_steps > 0 &&
  max_total_samples > 0 &&
  max_output_bytes > 0
}

///|
pub fn sandbox_config_valid_model(
  dimension : Int32,
  n_chains : Int32,
  n_steps : Int32,
  burn_in : Int32,
  max_chains : Int32,
  max_steps : Int32,
  max_total_samples : Int32,
  max_output_bytes : Int32,
) -> Bool where {
  proof_ensure: result => {
    result ==
    sandbox_config_positive_invariants(
      dimension, n_chains, n_steps, burn_in, max_chains, max_steps, max_total_samples,
      max_output_bytes,
    )
  },
} {
  dimension > 0 &&
  n_chains > 0 &&
  n_steps > 0 &&
  burn_in >= 0 &&
  max_chains > 0 &&
  max_steps > 0 &&
  max_total_samples > 0 &&
  max_output_bytes > 0
}

///|
pub fn serialized_length_valid_model(
  n_chains : Int32,
  n_steps : Int32,
  n_params : Int32,
  payload_bytes : Int64,
) -> Bool where {
  proof_axiomatized: true,
  proof_reasoning: "The current proof lowering does not support Int32-to-Int64 conversion; the exact payload-length equality is a trusted surface and is covered by runtime bridge tests.",
  proof_require: dimensions_positive(n_chains, n_steps, n_params),
  proof_ensure: result => {
    result ==
    serialized_length_invariant(n_chains, n_steps, n_params, payload_bytes)
  },
} {
  let total = n_chains.to_int64() * n_steps.to_int64() * n_params.to_int64()
  total <= 2147483647L &&
  payload_bytes > 0L &&
  payload_bytes % 8L == 0L &&
  payload_bytes == total * 8L
}
