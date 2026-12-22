///|
/// Canonical text serialization and deterministic hashes for sandbox
/// configuration and audit logs (`SBX1` / `AUD1`).

///|
fn sandbox_hex16(value : UInt64) -> String {
  let chars : Array[Char] = []
  for i in 0..<16 {
    let shift = (15 - i) * 4
    let nibble = ((value >> shift) & 0xFUL).to_int()
    let code = if nibble < 10 { 48 + nibble } else { 55 + nibble }
    chars.push(code.unsafe_to_char())
  }
  String::from_array(chars[:])
}

///|
fn sandbox_parse_hex_u64(text : String) -> UInt64? {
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
fn sandbox_parse_nonneg_i32(text : String) -> Int32? {
  if text.length() == 0 {
    return None
  }
  let mut value = 0
  for c in text {
    let code = c.to_int()
    if code < 48 || code > 57 {
      return None
    }
    let digit = code - 48
    if value > 214748364 || (value == 214748364 && digit > 7) {
      return None
    }
    value = value * 10 + digit
  }
  Some(value)
}

///|
fn sandbox_text_hash(text : String) -> UInt64 {
  let mut hash = 14695981039346656037UL
  for c in text {
    hash = (hash ^ c.to_int().to_uint64()) * 1099511628211UL
  }
  hash
}

///|
fn sandbox_write_line(
  out : StringBuilder,
  key : String,
  value : String,
) -> Unit {
  out.write_string(key)
  out.write_string("=")
  out.write_string(value)
  out.write_string("\n")
}

///|
fn sandbox_field_value(line : String, key : String) -> String? {
  match line.split_once("=") {
    Some(pair) =>
      if pair.0.to_owned() == key {
        Some(pair.1.to_owned())
      } else {
        None
      }
    None => None
  }
}

///|
fn sandbox_field_hex(line : String, key : String) -> UInt64? {
  match sandbox_field_value(line, key) {
    Some(text) => sandbox_parse_hex_u64(text)
    None => None
  }
}

///|
fn sandbox_field_i32(line : String, key : String) -> Int32? {
  match sandbox_field_value(line, key) {
    Some(text) => sandbox_parse_nonneg_i32(text)
    None => None
  }
}

///|
fn sandbox_precision_from_label(label : String) -> @experiment.PrecisionMode? {
  if label == "f64" {
    Some(@experiment.PrecisionF64)
  } else if label == "sim_f32" {
    Some(@experiment.PrecisionSimF32)
  } else if label == "sim_f16" {
    Some(@experiment.PrecisionSimF16)
  } else {
    None
  }
}

///|
fn sandbox_yes_no_text(value : Bool) -> String {
  if value {
    "1"
  } else {
    "0"
  }
}

///|
fn sandbox_parse_bool_flag(line : String, key : String) -> Bool? {
  match sandbox_field_value(line, key) {
    Some(value) =>
      if value == "1" {
        Some(true)
      } else if value == "0" {
        Some(false)
      } else {
        None
      }
    None => None
  }
}

///|
/// Stable canonical text serialization of a sandbox configuration.
pub fn SandboxConfig::to_text(self : SandboxConfig) -> String {
  let out = StringBuilder()
  out.write_string("SBX1\n")
  sandbox_write_line(out, "model", self.model.label())
  sandbox_write_line(out, "dimension", "\{self.dimension}")
  sandbox_write_line(out, "precision", self.precision.label())
  sandbox_write_line(out, "seed", sandbox_hex16(self.seed))
  sandbox_write_line(out, "n_chains", "\{self.n_chains}")
  sandbox_write_line(out, "n_steps", "\{self.n_steps}")
  sandbox_write_line(out, "burn_in", "\{self.burn_in}")
  let quota = self.quota
  sandbox_write_line(out, "quota.max_chains", "\{quota.max_chains}")
  sandbox_write_line(out, "quota.max_steps", "\{quota.max_steps}")
  sandbox_write_line(
    out,
    "quota.max_total_samples",
    "\{quota.max_total_samples}",
  )
  sandbox_write_line(out, "quota.max_output_bytes", "\{quota.max_output_bytes}")
  let capabilities = self.capabilities
  sandbox_write_line(
    out,
    "capabilities.allow_filesystem",
    sandbox_yes_no_text(capabilities.allow_filesystem),
  )
  sandbox_write_line(
    out,
    "capabilities.allow_network",
    sandbox_yes_no_text(capabilities.allow_network),
  )
  sandbox_write_line(
    out,
    "capabilities.module_count",
    "\{capabilities.allowed_modules.length()}",
  )
  for i, module_name in capabilities.allowed_modules {
    sandbox_write_line(out, "capabilities.module.\{i}", module_name)
  }
  sandbox_write_line(
    out,
    "capabilities.operation_count",
    "\{capabilities.allowed_operations.length()}",
  )
  for i, operation in capabilities.allowed_operations {
    sandbox_write_line(out, "capabilities.operation.\{i}", operation)
  }
  out.write_string("END\n")
  out.to_string()
}

///|
/// Parse a canonical `SBX1` configuration text. Malformed input is rejected
/// with `None`.
pub fn SandboxConfig::from_text(text : String) -> SandboxConfig? {
  let trimmed = text.trim()
  if trimmed.is_empty() {
    return None
  }
  let lines = trimmed.split("\n").collect()
  if lines.length() < 16 {
    return None
  }
  if lines[0].to_owned() != "SBX1" ||
    lines[lines.length() - 1].to_owned() != "END" {
    return None
  }
  let model_label = match sandbox_field_value(lines[1].to_owned(), "model") {
    Some(value) => value
    None => return None
  }
  let model = match sandbox_model_from_label(model_label) {
    Some(value) => value
    None => return None
  }
  let dimension = match sandbox_field_i32(lines[2].to_owned(), "dimension") {
    Some(value) => value
    None => return None
  }
  let precision_label = match
    sandbox_field_value(lines[3].to_owned(), "precision") {
    Some(value) => value
    None => return None
  }
  let precision = match sandbox_precision_from_label(precision_label) {
    Some(value) => value
    None => return None
  }
  let seed = match sandbox_field_hex(lines[4].to_owned(), "seed") {
    Some(value) => value
    None => return None
  }
  let n_chains = match sandbox_field_i32(lines[5].to_owned(), "n_chains") {
    Some(value) => value
    None => return None
  }
  let n_steps = match sandbox_field_i32(lines[6].to_owned(), "n_steps") {
    Some(value) => value
    None => return None
  }
  let burn_in = match sandbox_field_i32(lines[7].to_owned(), "burn_in") {
    Some(value) => value
    None => return None
  }
  let max_chains = match
    sandbox_field_i32(lines[8].to_owned(), "quota.max_chains") {
    Some(value) => value
    None => return None
  }
  let max_steps = match
    sandbox_field_i32(lines[9].to_owned(), "quota.max_steps") {
    Some(value) => value
    None => return None
  }
  let max_total_samples = match
    sandbox_field_i32(lines[10].to_owned(), "quota.max_total_samples") {
    Some(value) => value
    None => return None
  }
  let max_output_bytes = match
    sandbox_field_i32(lines[11].to_owned(), "quota.max_output_bytes") {
    Some(value) => value
    None => return None
  }
  let allow_filesystem = match
    sandbox_parse_bool_flag(
      lines[12].to_owned(),
      "capabilities.allow_filesystem",
    ) {
    Some(value) => value
    None => return None
  }
  let allow_network = match
    sandbox_parse_bool_flag(lines[13].to_owned(), "capabilities.allow_network") {
    Some(value) => value
    None => return None
  }
  let module_count = match
    sandbox_field_i32(lines[14].to_owned(), "capabilities.module_count") {
    Some(value) => value
    None => return None
  }
  if module_count > 4096 {
    return None
  }
  let mut pos = 15
  let modules : Array[String] = []
  for i in 0..<module_count {
    if pos >= lines.length() - 1 {
      return None
    }
    let key = "capabilities.module.\{i}"
    let value = match sandbox_field_value(lines[pos].to_owned(), key) {
      Some(entry) => entry
      None => return None
    }
    if !sandbox_is_token(value) {
      return None
    }
    modules.push(value)
    pos += 1
  }
  if pos >= lines.length() - 1 {
    return None
  }
  let operation_count = match
    sandbox_field_i32(lines[pos].to_owned(), "capabilities.operation_count") {
    Some(value) => value
    None => return None
  }
  pos += 1
  if operation_count > 4096 {
    return None
  }
  let operations : Array[String] = []
  for i in 0..<operation_count {
    if pos >= lines.length() - 1 {
      return None
    }
    let key = "capabilities.operation.\{i}"
    let value = match sandbox_field_value(lines[pos].to_owned(), key) {
      Some(entry) => entry
      None => return None
    }
    if !sandbox_is_token(value) {
      return None
    }
    operations.push(value)
    pos += 1
  }
  if pos != lines.length() - 1 || lines[pos].to_owned() != "END" {
    return None
  }
  let config = SandboxConfig::new(
    model,
    dimension,
    precision,
    seed,
    n_chains,
    n_steps,
    burn_in,
    SandboxQuota::new(
      max_chains, max_steps, max_total_samples, max_output_bytes,
    ),
    SandboxCapabilities::new(
      modules, operations, allow_filesystem, allow_network,
    ),
  )
  if !config.is_valid() {
    return None
  }
  Some(config)
}

///|
/// Deterministic FNV-1a 64-bit fingerprint of the canonical configuration text.
pub fn SandboxConfig::hash(self : SandboxConfig) -> UInt64 {
  sandbox_text_hash(self.to_text())
}

///|
priv enum SandboxAuditOptField {
  SandboxAuditOptNone
  SandboxAuditOptSome(UInt64)
}

///|
fn sandbox_audit_opt_from_field(field : SandboxAuditOptField) -> UInt64? {
  match field {
    SandboxAuditOptNone => None
    SandboxAuditOptSome(value) => Some(value)
  }
}

///|
fn sandbox_parse_opt_hex_field(
  line : String,
  key : String,
) -> SandboxAuditOptField? {
  match sandbox_field_value(line, key) {
    None => None
    Some(value) =>
      if value == "none" {
        Some(SandboxAuditOptNone)
      } else {
        match sandbox_parse_hex_u64(value) {
          Some(parsed) => Some(SandboxAuditOptSome(parsed))
          None => None
        }
      }
  }
}

///|
fn sandbox_parse_opt_token_field(line : String, key : String) -> String?? {
  match sandbox_field_value(line, key) {
    None => None
    Some(value) =>
      if value == "none" {
        Some(None)
      } else if sandbox_is_token(value) {
        Some(Some(value))
      } else {
        None
      }
  }
}

///|
fn sandbox_opt_hex_text(value : UInt64?) -> String {
  match value {
    None => "none"
    Some(hash) => sandbox_hex16(hash)
  }
}

///|
fn sandbox_opt_token_text(value : String?) -> String {
  match value {
    None => "none"
    Some(label) => label
  }
}

///|
/// Stable canonical text serialization of an audit log.
pub fn SandboxAuditLog::to_text(self : SandboxAuditLog) -> String {
  let out = StringBuilder()
  out.write_string("AUD1\n")
  sandbox_write_line(out, "request_id", self.request_id)
  sandbox_write_line(out, "backend", self.backend_name)
  sandbox_write_line(out, "summary", self.request_summary)
  sandbox_write_line(out, "config_hash", sandbox_hex16(self.config_hash))
  sandbox_write_line(out, "status", self.status.label())
  sandbox_write_line(out, "chain_hash", sandbox_opt_hex_text(self.chain_hash))
  sandbox_write_line(
    out,
    "diagnostic_hash",
    sandbox_opt_hex_text(self.diagnostic_hash),
  )
  sandbox_write_line(
    out,
    "certificate_hash",
    sandbox_opt_hex_text(self.certificate_hash),
  )
  sandbox_write_line(
    out,
    "certificate_status",
    sandbox_opt_token_text(self.certificate_status),
  )
  sandbox_write_line(
    out,
    "error_reason",
    sandbox_opt_token_text(self.error_reason),
  )
  out.write_string("END\n")
  out.to_string()
}

///|
/// Deterministic FNV-1a 64-bit fingerprint of the canonical audit log text.
pub fn SandboxAuditLog::hash(self : SandboxAuditLog) -> UInt64 {
  sandbox_text_hash(self.to_text())
}

///|
/// Parse a canonical `AUD1` audit log text. Malformed or inconsistent input
/// is rejected with `None`.
pub fn SandboxAuditLog::from_text(text : String) -> SandboxAuditLog? {
  let trimmed = text.trim()
  if trimmed.is_empty() {
    return None
  }
  let lines = trimmed.split("\n").collect()
  if lines.length() != 12 {
    return None
  }
  if lines[0].to_owned() != "AUD1" || lines[11].to_owned() != "END" {
    return None
  }
  let request_id = match
    sandbox_field_value(lines[1].to_owned(), "request_id") {
    Some(value) => value
    None => return None
  }
  if !sandbox_is_token(request_id) {
    return None
  }
  let backend_name = match sandbox_field_value(lines[2].to_owned(), "backend") {
    Some(value) => value
    None => return None
  }
  if !sandbox_is_token(backend_name) {
    return None
  }
  let request_summary = match
    sandbox_field_value(lines[3].to_owned(), "summary") {
    Some(value) => value
    None => return None
  }
  let config_hash = match
    sandbox_field_hex(lines[4].to_owned(), "config_hash") {
    Some(value) => value
    None => return None
  }
  let status_label = match sandbox_field_value(lines[5].to_owned(), "status") {
    Some(value) => value
    None => return None
  }
  let status = if status_label == "succeeded" {
    SandboxExecutionSucceeded
  } else if status_label == "failed" {
    SandboxExecutionFailed
  } else {
    return None
  }
  let chain_hash = match
    sandbox_parse_opt_hex_field(lines[6].to_owned(), "chain_hash") {
    Some(field) => sandbox_audit_opt_from_field(field)
    None => return None
  }
  let diagnostic_hash = match
    sandbox_parse_opt_hex_field(lines[7].to_owned(), "diagnostic_hash") {
    Some(field) => sandbox_audit_opt_from_field(field)
    None => return None
  }
  let certificate_hash = match
    sandbox_parse_opt_hex_field(lines[8].to_owned(), "certificate_hash") {
    Some(field) => sandbox_audit_opt_from_field(field)
    None => return None
  }
  let certificate_status = match
    sandbox_parse_opt_token_field(lines[9].to_owned(), "certificate_status") {
    Some(value) => value
    None => return None
  }
  let error_reason = match
    sandbox_parse_opt_token_field(lines[10].to_owned(), "error_reason") {
    Some(value) => value
    None => return None
  }
  let consistent = match status {
    SandboxExecutionSucceeded =>
      chain_hash is Some(_) &&
      diagnostic_hash is Some(_) &&
      certificate_hash is Some(_) &&
      certificate_status is Some(_) &&
      error_reason is None
    SandboxExecutionFailed =>
      chain_hash is None &&
      diagnostic_hash is None &&
      certificate_hash is None &&
      certificate_status is None &&
      error_reason is Some(_)
  }
  if !consistent {
    return None
  }
  Some({
    request_id,
    backend_name,
    request_summary,
    config_hash,
    status,
    chain_hash,
    diagnostic_hash,
    certificate_hash,
    certificate_status,
    error_reason,
  })
}
