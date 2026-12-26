#!/usr/bin/env python3
"""Generate a reference fixture for MoonBit parity tests.

The script uses only the Python standard library for required sections.
NumPy, SciPy, and ArviZ are detected at runtime and recorded in the fixture;
NumPy provides the additional independent vectorized diagnostic reference,
SciPy provides detmath reference values (expm1/xlogy/sqrtm), and ArviZ provides
the split R-hat reference when available. Missing optional packages are
reported explicitly and are never fabricated.
"""

from __future__ import annotations

import argparse
import json
import math
import platform
import struct
import sys
from pathlib import Path
from typing import Any, List, Optional

MASK64 = (1 << 64) - 1
GAMMA = 0x9E3779B97F4A7C15
FNV_OFFSET = 14695981039346656037
FNV_PRIME = 1099511628211

try:
    import numpy as np  # type: ignore
except Exception:  # pragma: no cover - optional dependency
    np = None

try:
    import scipy  # type: ignore
    import scipy.linalg as scipy_linalg  # type: ignore
    import scipy.special as scipy_special  # type: ignore
except Exception:  # pragma: no cover - optional dependency
    scipy = None
    scipy_linalg = None
    scipy_special = None

try:
    import arviz  # type: ignore
except Exception:  # pragma: no cover - optional dependency
    arviz = None


def u64(value: int) -> int:
    return value & MASK64


def hex64(value: int) -> str:
    return f"{value & MASK64:016X}"


def double_bits(value: float) -> int:
    return int.from_bytes(struct.pack(">d", float(value)), "big")


def double_hex(value: float) -> str:
    return hex64(double_bits(value))


def bits_double(bits: int) -> float:
    return struct.unpack(">d", (bits & MASK64).to_bytes(8, "big"))[0]


def splitmix64(state: int) -> int:
    z0 = u64(state + GAMMA)
    z1 = u64((z0 ^ (z0 >> 30)) * 0xBF58476D1CE4E5B9)
    z2 = u64((z1 ^ (z1 >> 27)) * 0x94D049BB133111EB)
    return z2 ^ (z2 >> 31)


def rotl64(x: int, shift: int) -> int:
    x &= MASK64
    return ((x << shift) & MASK64) | (x >> (64 - shift))


class Xoshiro256StarStar:
    def __init__(self, seed: int) -> None:
        self.state = [
            splitmix64(seed),
            splitmix64(u64(seed + GAMMA)),
            splitmix64(u64(seed + GAMMA * 2)),
            splitmix64(u64(seed + GAMMA * 3)),
        ]

    def next_u64(self) -> int:
        s = self.state
        result = u64(rotl64(u64(s[1] * 5), 7) * 9)
        t = u64(s[1] << 17)
        s[2] ^= s[0]
        s[3] ^= s[1]
        s[1] ^= s[2]
        s[0] ^= s[3]
        s[2] ^= t
        s[3] = rotl64(s[3], 45)
        return result

    def uniform_open01(self) -> float:
        return float(self.next_u64() >> 11) * 1.1102230246251565e-16

    def next_below(self, upper_bound: int) -> int:
        bound = upper_bound
        threshold = ((0 - bound) & MASK64) % bound
        value = self.next_u64()
        while value < threshold:
            value = self.next_u64()
        return value % bound


def fnv_mix_u64(value_hash: int, value: int) -> int:
    result = value_hash
    for i in range(8):
        byte = (value >> (8 * i)) & 0xFF
        result = u64((result ^ byte) * FNV_PRIME)
    return result


def state_hash(rng: Xoshiro256StarStar) -> int:
    h = FNV_OFFSET
    for word in rng.state:
        h = fnv_mix_u64(h, word)
    return h


def output_hash(seed: int, count: int) -> int:
    rng = Xoshiro256StarStar(seed)
    h = FNV_OFFSET
    for _ in range(count):
        h = fnv_mix_u64(h, rng.next_u64())
    return h


def fnv1a_bytes(data: bytes) -> int:
    h = FNV_OFFSET
    for byte in data:
        h = u64((h ^ byte) * FNV_PRIME)
    return h


def chain_bytes(
    n_chains: int,
    n_steps: int,
    n_params: int,
    seed: int,
    model_name: str,
    kernel_name: str,
    values: List[float],
) -> bytes:
    out = bytearray()
    out.extend(b"MCMC")
    out.append(1)
    out.extend(struct.pack("<III", n_chains, n_steps, n_params))
    out.extend(struct.pack("<Q", seed & MASK64))
    for name in (model_name, kernel_name):
        chars = list(name)
        out.extend(struct.pack("<I", len(chars)))
        for ch in chars:
            out.extend(struct.pack("<I", ord(ch)))
    for value in values:
        out.extend(struct.pack("<Q", double_bits(value)))
    return bytes(out)


def nested_chains(
    n_chains: int,
    n_steps: int,
    n_params: int,
    flat_values: List[float],
) -> List[List[List[float]]]:
    chains: List[List[List[float]]] = []
    index = 0
    for _c in range(n_chains):
        chain: List[List[float]] = []
        for _t in range(n_steps):
            step: List[float] = []
            for _p in range(n_params):
                step.append(flat_values[index])
                index += 1
            chain.append(step)
        chains.append(chain)
    return chains


def _safe_sqrt(value: float) -> float:
    if math.isnan(value) or value < 0.0:
        return float("nan")
    if math.isinf(value):
        return value
    return math.sqrt(value)


def split_rhat(
    chains: List[List[List[float]]], param: int, half: int
) -> tuple[float, float, float, bool, bool]:
    n_chains = len(chains)
    m = n_chains * 2
    means = [0.0] * m
    variances = [0.0] * m
    for chain in range(n_chains):
        for part in range(2):
            start = part * half
            s = 0.0
            for t in range(half):
                value = chains[chain][start + t][param]
                if not math.isfinite(value):
                    return math.nan, math.nan, math.nan, False, True
                s += value
            mean = s / float(half)
            sum_sq = 0.0
            for t in range(half):
                delta = chains[chain][start + t][param] - mean
                sum_sq += delta * delta
            index = chain * 2 + part
            means[index] = mean
            variances[index] = sum_sq / float(half - 1)
    grand_mean = 0.0
    for value in means:
        grand_mean += value
    grand_mean /= float(m)
    between_sum = 0.0
    for value in means:
        delta = value - grand_mean
        between_sum += delta * delta
    between = float(half) / float(m - 1) * between_sum
    within = 0.0
    for value in variances:
        within += value
    within /= float(m)
    if not math.isfinite(between) or not math.isfinite(within):
        return math.nan, math.nan, math.nan, False, True
    if within <= 0.0:
        return math.nan, math.nan, within, True, False
    var_hat = float(half - 1) / float(half) * within + between / float(half)
    r_hat = _safe_sqrt(var_hat / within)
    if not math.isfinite(r_hat) or not math.isfinite(var_hat):
        return math.nan, math.nan, within, False, True
    return r_hat, var_hat, within, False, False


def chain_means_and_gamma0(
    chains: List[List[List[float]]], param: int, n_steps: int
) -> tuple[List[float], List[float], bool]:
    n_chains = len(chains)
    means = [0.0] * n_chains
    gamma0 = [0.0] * n_chains
    n = float(n_steps)
    for chain in range(n_chains):
        s = 0.0
        for t in range(n_steps):
            value = chains[chain][t][param]
            if not math.isfinite(value):
                return means, gamma0, False
            s += value
        mean = s / n
        sum_sq = 0.0
        for t in range(n_steps):
            delta = chains[chain][t][param] - mean
            sum_sq += delta * delta
        means[chain] = mean
        gamma0[chain] = sum_sq / n
    return means, gamma0, True


def pooled_autocorrelation(
    chains: List[List[List[float]]],
    param: int,
    means: List[float],
    gamma0: List[float],
    lag: int,
) -> float:
    n_chains = len(chains)
    n_steps = len(chains[0])
    denominator = float(n_steps - lag)
    total = 0.0
    for chain in range(n_chains):
        base = gamma0[chain]
        if base <= 0.0:
            total += 1.0 if lag == 0 else 0.0
        else:
            mean = means[chain]
            covariance = 0.0
            for t in range(n_steps - lag):
                a = chains[chain][t][param] - mean
                b = chains[chain][t + lag][param] - mean
                covariance += a * b
            covariance /= denominator
            total += covariance / base
    return total / float(n_chains)


def compute_ess(chains: List[List[List[float]]], param: int) -> float:
    n_steps = len(chains[0])
    n_chains = len(chains)
    means, gamma0, finite = chain_means_and_gamma0(chains, param, n_steps)
    if not finite:
        return math.nan
    total_gamma0 = sum(gamma0)
    if total_gamma0 <= 0.0:
        return math.nan
    pair_sum = 0.0
    pair_index = 0
    while pair_index * 2 < n_steps:
        even_lag = pair_index * 2
        rho_even = pooled_autocorrelation(chains, param, means, gamma0, even_lag)
        odd_lag = even_lag + 1
        rho_odd = (
            pooled_autocorrelation(chains, param, means, gamma0, odd_lag)
            if odd_lag < n_steps
            else 0.0
        )
        pair = rho_even + rho_odd
        if pair <= 0.0:
            break
        pair_sum += pair
        pair_index += 1
    tau = -1.0 + 2.0 * pair_sum
    if tau < 1.0:
        tau = 1.0
    ess = float(n_chains * n_steps) / tau
    if not math.isfinite(ess):
        return math.nan
    return ess


STATUS_SEVERITY = {
    "trusted": 0,
    "low_ess": 1,
    "high_rhat": 2,
    "degenerate_variance": 3,
    "non_finite": 4,
    "insufficient_samples": 5,
}


def _worse(a: str, b: str) -> str:
    return a if STATUS_SEVERITY[a] >= STATUS_SEVERITY[b] else b


def _insufficient(status: str) -> dict[str, Any]:
    return {
        "r_hat": math.nan,
        "ess": math.nan,
        "mcse": math.nan,
        "status": status,
    }


def analyze_parameter(
    chains: List[List[List[float]]], param: int, half: int
) -> dict[str, Any]:
    r_hat, var_hat, _within, degenerate, non_finite = split_rhat(
        chains, param, half
    )
    if non_finite:
        return _insufficient("non_finite")
    if degenerate:
        return _insufficient("degenerate_variance")
    ess = compute_ess(chains, param)
    if not math.isfinite(ess) or ess <= 0.0:
        return _insufficient("degenerate_variance")
    mcse = _safe_sqrt(var_hat / ess)
    if not math.isfinite(mcse) or not math.isfinite(r_hat):
        return _insufficient("non_finite")
    if r_hat > 1.01:
        status = "high_rhat"
    elif ess < 400.0:
        status = "low_ess"
    else:
        status = "trusted"
    return {"r_hat": r_hat, "ess": ess, "mcse": mcse, "status": status}


def diagnose(chains: List[List[List[float]]]) -> dict[str, Any]:
    n_chains = len(chains)
    n_steps = len(chains[0])
    n_params = len(chains[0][0])
    insufficient = n_chains < 2 or n_steps < 4
    half = n_steps // 2
    parameters = []
    overall = "trusted"
    for param in range(n_params):
        result = (
            _insufficient("insufficient_samples")
            if insufficient
            else analyze_parameter(chains, param, half)
        )
        parameters.append(result)
        overall = _worse(overall, result["status"])
    return {
        "n_chains": n_chains,
        "n_steps": n_steps,
        "n_params": n_params,
        "overall_status": overall,
        "params": parameters,
    }


def diagnose_numpy(
    chains: List[List[List[float]]],
) -> Optional[dict[str, Any]]:
    if np is None:
        return None
    arr = np.array(chains, dtype=np.float64)  # C, T, P
    n_chains, n_steps, n_params = arr.shape
    insufficient = n_chains < 2 or n_steps < 4
    half = n_steps // 2
    params_out = []
    overall = "trusted"
    for param in range(n_params):
        if insufficient:
            result = _insufficient("insufficient_samples")
        else:
            data = arr[:, :, param]  # C, T
            first = data[:, :half]
            second = data[:, half : 2 * half]
            parts = np.concatenate([first, second], axis=0)  # 2C, half
            if not np.all(np.isfinite(parts)):
                result = _insufficient("non_finite")
            else:
                means = parts.mean(axis=1)
                variances = parts.var(axis=1, ddof=1)
                grand_mean = means.mean()
                between = float(half) / float(2 * n_chains - 1) * np.sum(
                    (means - grand_mean) ** 2
                )
                within = variances.mean()
                if not math.isfinite(float(between)) or not math.isfinite(
                    float(within)
                ):
                    result = _insufficient("non_finite")
                elif within <= 0.0:
                    result = _insufficient("degenerate_variance")
                else:
                    var_hat = float(half - 1) / float(half) * within + between / float(
                        half
                    )
                    r_hat = float(math.sqrt(var_hat / within))
                    if not np.all(np.isfinite(data)):
                        ess = math.nan
                    else:
                        means_chain = data.mean(axis=1)
                        gamma0 = np.mean(
                            (data - means_chain[:, None]) ** 2, axis=1
                        )
                        if float(gamma0.sum()) <= 0.0:
                            ess = math.nan
                        else:
                            def pooled(lag: int) -> float:
                                denominator = float(n_steps - lag)
                                cov = np.sum(
                                    (data[:, : n_steps - lag] - means_chain[:, None])
                                    * (
                                        data[:, lag:n_steps]
                                        - means_chain[:, None]
                                    ),
                                    axis=1,
                                )
                                cov = cov / denominator
                                ratios = np.where(
                                    gamma0 > 0.0,
                                    cov / np.where(gamma0 > 0.0, gamma0, 1.0),
                                    np.where(lag == 0, 1.0, 0.0),
                                )
                                return float(ratios.mean())
                            pair_sum = 0.0
                            pair_index = 0
                            while pair_index * 2 < n_steps:
                                even_lag = pair_index * 2
                                rho_even = pooled(even_lag)
                                odd_lag = even_lag + 1
                                rho_odd = (
                                    pooled(odd_lag) if odd_lag < n_steps else 0.0
                                )
                                pair = rho_even + rho_odd
                                if pair <= 0.0:
                                    break
                                pair_sum += pair
                                pair_index += 1
                            tau = max(1.0, -1.0 + 2.0 * pair_sum)
                            ess = float(n_chains * n_steps) / tau
                    if not math.isfinite(ess) or ess <= 0.0:
                        result = _insufficient("degenerate_variance")
                    else:
                        mcse = float(math.sqrt(var_hat / ess))
                        if r_hat > 1.01:
                            status = "high_rhat"
                        elif ess < 400.0:
                            status = "low_ess"
                        else:
                            status = "trusted"
                        result = {
                            "r_hat": r_hat,
                            "ess": ess,
                            "mcse": mcse,
                            "status": status,
                        }
        params_out.append(result)
        overall = _worse(overall, result["status"])
    return {
        "n_chains": n_chains,
        "n_steps": n_steps,
        "n_params": n_params,
        "overall_status": overall,
        "params": params_out,
    }


def metric_json(value: float) -> dict[str, Any]:
    if math.isnan(value):
        return {"kind": "nan", "bits": "7FF8000000000000"}
    if math.isinf(value):
        return {
            "kind": "pos_inf" if value > 0 else "neg_inf",
            "bits": "7FF0000000000000" if value > 0 else "FFF0000000000000",
        }
    return {"kind": "finite", "bits": double_hex(value)}


def diagnose_json(result: dict[str, Any]) -> dict[str, Any]:
    return {
        "n_chains": result["n_chains"],
        "n_steps": result["n_steps"],
        "n_params": result["n_params"],
        "overall_status": result["overall_status"],
        "params": [
            {
                "status": param["status"],
                "r_hat": metric_json(param["r_hat"]),
                "ess": metric_json(param["ess"]),
                "mcse": metric_json(param["mcse"]),
            }
            for param in result["params"]
        ],
    }


def scipy_detmath_reference(func_name: str, value: float) -> Optional[float]:
    if scipy_special is None:
        return None
    try:
        if func_name == "det_exp":
            return float(scipy_special.expm1(value) + 1.0)
        if func_name == "det_log":
            return float(scipy_special.xlogy(1.0, value))
        if func_name == "det_sqrt":
            if scipy_linalg is None or np is None:
                return None
            result = scipy_linalg.sqrtm(np.array([[value]], dtype=np.float64))[0, 0]
            return float(np.real(result))
    except Exception:
        return None
    return None


def diagnose_arviz(chains: List[List[List[float]]]) -> Optional[dict[str, Any]]:
    if arviz is None or np is None:
        return None
    try:
        import xarray as xr  # type: ignore
    except Exception:
        return None
    try:
        array = np.array(chains, dtype=np.float64)
        data = xr.DataArray(array, dims=("chain", "draw", "param"))
        r_hat = np.asarray(arviz.rhat(data, method="split").values).reshape(-1)
        ess = np.asarray(arviz.ess(data, method="bulk").values).reshape(-1)
        mcse = np.asarray(arviz.mcse(data, method="mean").values).reshape(-1)
        return {
            "r_hat": [metric_json(float(value)) for value in r_hat],
            "ess_bulk": [metric_json(float(value)) for value in ess],
            "mcse_mean": [metric_json(float(value)) for value in mcse],
            "methods": {"r_hat": "split", "ess": "bulk", "mcse": "mean"},
        }
    except Exception:
        return None


def make_main_case() -> dict[str, Any]:
    n_chains, n_steps, n_params = 4, 40, 2
    seed = 20260707
    model_name = "parity-reference"
    kernel_name = "python-ref"
    flat: List[float] = []
    for c in range(n_chains):
        for t in range(n_steps):
            for p in range(n_params):
                value = (
                    (((c + 3) * (t + 5) * (p + 7) * 17)
                     + (t * t * 13)
                     + c * 29
                     + p * 41)
                    % 997
                ) / 1000.0 + 0.02 * c
                flat.append(value)
    chains = nested_chains(n_chains, n_steps, n_params, flat)
    raw = chain_bytes(
        n_chains, n_steps, n_params, seed, model_name, kernel_name, flat
    )
    stdlib = diagnose(chains)
    numpy_result = diagnose_numpy(chains) if np is not None else None
    arviz_result = diagnose_arviz(chains)
    return {
        "name": "main_reference_chains",
        "n_chains": n_chains,
        "n_steps": n_steps,
        "n_params": n_params,
        "seed": hex64(seed),
        "model_name": model_name,
        "kernel_name": kernel_name,
        "data_bits": [double_hex(value) for value in flat],
        "canonical_bytes_hex": raw.hex().upper(),
        "chain_hash": hex64(fnv1a_bytes(raw)),
        "reference_stdlib": diagnose_json(stdlib),
        "reference_numpy": diagnose_json(numpy_result)
        if numpy_result is not None
        else None,
        "reference_arviz": arviz_result,
    }


def make_special_case(
    name: str,
    n_chains: int,
    n_steps: int,
    n_params: int,
    seed: int,
    model_name: str,
    kernel_name: str,
    flat: List[float],
) -> dict[str, Any]:
    chains = nested_chains(n_chains, n_steps, n_params, flat)
    raw = chain_bytes(
        n_chains, n_steps, n_params, seed, model_name, kernel_name, flat
    )
    result = diagnose(chains)
    return {
        "name": name,
        "n_chains": n_chains,
        "n_steps": n_steps,
        "n_params": n_params,
        "seed": hex64(seed),
        "model_name": model_name,
        "kernel_name": kernel_name,
        "data_bits": [double_hex(value) for value in flat],
        "canonical_bytes_hex": raw.hex().upper(),
        "chain_hash": hex64(fnv1a_bytes(raw)),
        "reference_stdlib": diagnose_json(result),
        "reference_numpy": None,
    }


def make_diagnostics_cases() -> List[dict[str, Any]]:
    cases = [make_main_case()]
    cases.append(
        make_special_case(
            "constant_degenerate",
            2,
            6,
            1,
            101,
            "parity-constant",
            "python-ref",
            [3.0] * 12,
        )
    )
    cases.append(
        make_special_case(
            "insufficient_samples",
            1,
            6,
            1,
            102,
            "parity-short",
            "python-ref",
            [0.5] * 6,
        )
    )
    nonfinite = [0.25] * 12
    nonfinite[1] = math.nan
    cases.append(
        make_special_case(
            "non_finite_input",
            2,
            6,
            1,
            103,
            "parity-nan",
            "python-ref",
            nonfinite,
        )
    )
    signed_zero = [-0.0, 0.0, -0.0, 0.0] * 2
    cases.append(
        make_special_case(
            "signed_zero_degenerate",
            2,
            4,
            1,
            104,
            "parity-zero",
            "python-ref",
            signed_zero,
        )
    )
    return cases


def build_fixture() -> dict[str, Any]:
    splitmix_inputs = [0, 1, 0x9E3779B97F4A7C15, 0xDEADBEEFCAFEBABE]
    rng_seed0 = Xoshiro256StarStar(0)
    seed0_outputs = [rng_seed0.next_u64() for _ in range(8)]
    state_hash_after_outputs = state_hash(rng_seed0)
    rng_seed42_uniform = Xoshiro256StarStar(42)
    uniform_bits = [double_hex(rng_seed42_uniform.uniform_open01()) for _ in range(4)]
    rng_seed42_below = Xoshiro256StarStar(42)
    next_below_17 = [rng_seed42_below.next_below(17) for _ in range(8)]

    detmath_tolerances = {
        "det_exp": {
            "abs": 1.0e-15,
            "rel": 1.0e-12,
            "basis": "det_exp ApproxError engineering bound (abs 1e-15, rel 1e-13) plus 10x headroom for Python math/NumPy/SciPy comparison",
        },
        "det_log": {
            "abs": 1.0e-14,
            "rel": 1.0e-12,
            "basis": "det_log ApproxError engineering bound (abs 1e-14, rel 1e-13) plus headroom for Python math/NumPy/SciPy comparison",
        },
        "det_sqrt": {
            "abs": 1.0e-15,
            "rel": 1.0e-12,
            "basis": "det_sqrt ApproxError engineering bound (abs 0, rel 1e-14) plus headroom for Python math/NumPy/SciPy comparison",
        },
    }

    subnormal = bits_double(1)
    detmath_inputs: dict[str, List[float]] = {
        "det_exp": [-10.0, -1.0, 0.0, 1.0, 1.5, 2.5, 10.0, 700.0, 0.123456789],
        "det_log": [0.5, 1.0, 2.0, 10.0, 1.0e-300, subnormal],
        "det_sqrt": [0.25, 2.0, 3.0, 1.0e300, subnormal],
    }
    math_funcs = {"det_exp": math.exp, "det_log": math.log, "det_sqrt": math.sqrt}
    numpy_funcs = {
        "det_exp": np.exp if np is not None else None,
        "det_log": np.log if np is not None else None,
        "det_sqrt": np.sqrt if np is not None else None,
    }

    detmath_entries = []
    for func_name, inputs in detmath_inputs.items():
        tol = detmath_tolerances[func_name]
        for value in inputs:
            ref_math = math_funcs[func_name](value)
            entry: dict[str, Any] = {
                "function": func_name,
                "input_bits": double_hex(value),
                "reference_math": metric_json(ref_math),
                "abs_tol": tol["abs"],
                "rel_tol": tol["rel"],
            }
            if np is not None:
                ref_np = float(numpy_funcs[func_name](value))
                entry["reference_numpy"] = metric_json(ref_np)
            else:
                entry["reference_numpy"] = None
            ref_scipy = scipy_detmath_reference(func_name, value)
            entry["reference_scipy"] = (
                metric_json(ref_scipy) if ref_scipy is not None else None
            )
            detmath_entries.append(entry)

    zero = 0.0
    neg_zero = -0.0
    pos_inf = float("inf")
    neg_inf = float("-inf")
    nan = float("nan")
    special_specs = [
        ("det_exp", nan, "nan"),
        ("det_exp", pos_inf, "pos_inf"),
        ("det_exp", neg_inf, "zero"),
        ("det_log", zero, "neg_inf"),
        ("det_log", neg_zero, "neg_inf"),
        ("det_log", -1.0, "nan"),
        ("det_log", pos_inf, "pos_inf"),
        ("det_sqrt", 0.0, "preserve_positive_zero"),
        ("det_sqrt", neg_zero, "preserve_negative_zero"),
        ("det_sqrt", -1.0, "nan"),
        ("det_sqrt", pos_inf, "pos_inf"),
    ]
    detmath_special = []
    for func_name, value, expected_kind in special_specs:
        detmath_special.append(
            {
                "function": func_name,
                "input_bits": double_hex(value),
                "expected_kind": expected_kind,
                "source": "documented_project_contract",
            }
        )

    notes = [
        "All exact integer, hash, and bit-pattern values are stored as hexadecimal strings.",
        "Floating reference metrics are stored as IEEE-754 bit patterns plus kind (finite/nan/pos_inf/neg_inf).",
        "Python math raises ValueError for det_log(0), det_log(-1) and det_sqrt(-1); special cases are compared to the documented project contract instead of Python exceptions.",
        "Tolerances are explicit in the fixture; tolerance comparison uses abs(actual-reference) <= abs_tol + rel_tol * abs(reference).",
    ]
    if np is not None:
        notes.append(
            f"NumPy {getattr(np, '__version__', 'unknown')} detected and used for an additional vectorized diagnostic reference."
        )
    else:
        notes.append(
            "NumPy not installed; diagnostics reference uses the Python standard-library implementation only (backend=stdlib)."
        )
    if scipy_special is not None or scipy_linalg is not None:
        notes.append(
            f"SciPy {getattr(scipy, '__version__', 'unknown')} detected and used for detmath references: scipy.special.expm1 for exp, scipy.special.xlogy(1, x) for log, and scipy.linalg.sqrtm for sqrt."
        )
    else:
        notes.append(
            "SciPy not installed; no SciPy detmath reference path was run (not fabricated)."
        )
    if arviz is not None:
        notes.append(
            f"ArviZ {getattr(arviz, '__version__', 'unknown')} detected and used for split R-hat on main_reference_chains via arviz.rhat(..., method='split'); ArviZ bulk ESS and mean MCSE use different estimator definitions and are recorded as informational references (not tight-tolerance assertions)."
        )
    else:
        notes.append(
            "ArviZ not installed; no ArviZ reference path was run (not fabricated)."
        )

    fixture = {
        "format_version": 1,
        "generator": "tools/gen_reference.py",
        "environment": {
            "python_version": platform.python_version(),
            "python_implementation": platform.python_implementation(),
            "platform": platform.platform(),
            "numpy_version": getattr(np, "__version__", None) if np is not None else None,
            "scipy_version": getattr(scipy, "__version__", None)
            if scipy is not None
            else None,
            "arviz_version": getattr(arviz, "__version__", None)
            if arviz is not None
            else None,
            "diagnostics_backends": ["stdlib"]
            + (["numpy"] if np is not None else [])
            + (["arviz"] if arviz is not None else []),
            "detmath_backends": ["math"]
            + (["numpy"] if np is not None else [])
            + (
                ["scipy"]
                if scipy_special is not None or scipy_linalg is not None
                else []
            ),
            "reference_backends": ["stdlib"]
            + (["numpy"] if np is not None else [])
            + (
                ["scipy"]
                if scipy_special is not None or scipy_linalg is not None
                else []
            )
            + (["arviz"] if arviz is not None else []),
            "command": "python tools/gen_reference.py --output tools/reference_fixture.json",
            "notes": notes,
        },
        "rng": {
            "splitmix64": [
                {"input": hex64(value), "output": hex64(splitmix64(value))}
                for value in splitmix_inputs
            ],
            "xoshiro256starstar_seed0": {
                "seed": "0000000000000000",
                "outputs": [hex64(value) for value in seed0_outputs],
                "state_hash_after_outputs": hex64(state_hash_after_outputs),
                "output_hash_16": hex64(output_hash(0, 16)),
            },
            "uniform_open01_seed42_bits": uniform_bits,
            "next_below_17_seed42": next_below_17,
        },
        "detmath_tolerances": detmath_tolerances,
        "detmath": detmath_entries,
        "detmath_special": detmath_special,
        "diagnostics_tolerances": {
            "abs": 1.0e-12,
            "rel": 1.0e-9,
            "basis": "det_sqrt engineering bound ~1e-14 plus different summation order and independent NumPy/Python reference implementations; ArviZ split R-hat (method='split') is compared within this tolerance, while ArviZ bulk ESS/mean MCSE are informational due estimator differences; relative 1e-9 is a conservative cross-implementation tolerance, not a formal error bound.",
        },
        "diagnostics_cases": make_diagnostics_cases(),
    }
    return fixture


def moonbit_fixture_source(text: str) -> str:
    lines = text.splitlines()
    body = "\n".join("    #|" + line for line in lines)
    return (
        "///|\n"
        "/// Generated from tools/reference_fixture.json; do not edit by hand.\n"
        "fn reference_fixture_text() -> String {\n"
        "  let text =\n"
        f"{body}\n"
        "  text\n"
        "}\n"
    )


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    script_dir = Path(__file__).resolve().parent
    default_output = script_dir / "reference_fixture.json"
    default_mbt_output = script_dir.parent / "parity" / "reference_fixture_data_test.mbt"
    parser.add_argument("--output", type=Path, default=default_output)
    parser.add_argument(
        "--mbt-output",
        type=Path,
        default=default_mbt_output,
        help="MoonBit test embedding of the fixture for backends without filesystem access",
    )
    args = parser.parse_args()

    fixture = build_fixture()
    args.output.parent.mkdir(parents=True, exist_ok=True)
    text = json.dumps(fixture, indent=2, sort_keys=True, ensure_ascii=False, allow_nan=False)
    args.output.write_text(text + "\n", encoding="utf-8", newline="\n")
    if args.mbt_output is not None:
        args.mbt_output.parent.mkdir(parents=True, exist_ok=True)
        args.mbt_output.write_text(
            moonbit_fixture_source(text), encoding="utf-8", newline="\n"
        )

    env = fixture["environment"]
    print(f"wrote {args.output}")
    if args.mbt_output is not None:
        print(f"wrote {args.mbt_output}")
    print(
        "python={python} numpy={numpy} scipy={scipy} arviz={arviz} reference_backends={backends} diagnostics_backends={diagnostics}".format(
            python=env["python_version"],
            numpy=env["numpy_version"] or "missing",
            scipy=env["scipy_version"] or "missing",
            arviz=env["arviz_version"] or "missing",
            backends=",".join(env["reference_backends"]),
            diagnostics=",".join(env["diagnostics_backends"]),
        )
    )
    print(
        "splitmix64={} detmath={} detmath_special={} diagnostics_cases={}".format(
            len(fixture["rng"]["splitmix64"]),
            len(fixture["detmath"]),
            len(fixture["detmath_special"]),
            len(fixture["diagnostics_cases"]),
        )
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
