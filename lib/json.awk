# The JSON reader and writer that lib/json uses when jq is not installed. It runs in the C locale, so each character
# is a byte, and works in any POSIX awk: BWK awk on macOS, mawk and gawk on Linux, and gawk in Git Bash.
#
# ENVIRON["JSON_MODE"] is one of:
#   value    prints the value at the path: a string decoded, anything else as compact JSON, and nothing when it is
#            missing, null, or false
#   values   like value, but prints each element of an array on its own line
#   compact  prints the value at the path as compact JSON, and nothing when it is missing or null
#   string   prints standard input as a JSON string
#   fields   like value for each top-level key in the path, one line each, empty for a key that is missing
# ENVIRON["JSON_PATH"] holds the object keys of the path, separated by \034; empty is the whole document.
#
# value and values print decoded strings for Bash's printf %b, with each backslash doubled and each \u escape as the
# octal escapes of its UTF-8 bytes, because awk implementations disagree on how printf %c writes a byte above 127. A document that
# is not exactly one valid JSON value prints nothing and exits 1.

BEGIN {
  mode = ENVIRON["JSON_MODE"]
  path = ENVIRON["JSON_PATH"]
  depth = path == "" ? 0 : split(path, keys, "\034")
  # fields reads each key at the top level, rather than the path of keys.
  if (mode == "fields") {
    for (i = 1; i <= depth; i++) field[double_backslashes(keys[i])] = 1
    depth = 1
  }
  # Decoded keys have their backslashes doubled, so the path's do too.
  for (i = 1; i <= depth; i++) keys[i] = double_backslashes(keys[i])
  for (i = 0; i < 16; i++) hex[sprintf("%x", i)] = hex[sprintf("%X", i)] = i
  for (i = 1; i < 32; i++) escape[sprintf("%c", i)] = sprintf("\\u%04x", i)
  escape["\""] = "\\\""
  escape["\\"] = "\\\\"
  escape["\b"] = "\\b"
  escape["\f"] = "\\f"
  escape["\n"] = "\\n"
  escape["\r"] = "\\r"
  escape["\t"] = "\\t"
}

{ doc = NR == 1 ? $0 : doc "\n" $0 }

END {
  n = split(doc, c, "")
  if (mode == "string") {
    printf "\""
    run = 1
    for (i = 1; i <= n; i++) {
      if (c[i] in escape) {
        printf "%s%s", substr(doc, run, i - run), escape[c[i]]
        run = i + 1
      }
    }
    printf "%s\"\n", substr(doc, run)
    exit 0
  }

  p = 1
  found = 0
  parse(0, 1)
  space()
  if (error || p <= n) exit 1
  if (mode == "fields") {
    for (i = 1; i <= split(path, keys, "\034"); i++) {
      key = double_backslashes(keys[i])
      if (key in field_type && field_type[key] != "null" && field_type[key] != "false")
        print_value(field_start[key], field_end[key])
      else printf "\n"
    }
    exit 0
  }
  if (!found || found_type == "null") exit 0
  if (mode == "compact") {
    compact(found_start, found_end)
    printf "\n"
  } else if (found_type == "false") {
    exit 0
  } else if (mode == "values" && found_type == "array") {
    for (i = 1; i <= elements; i++) print_value(element_start[i], element_end[i])
  } else {
    print_value(found_start, found_end)
  }
}

function fail() {
  error = 1
  p = n + 1
}

function space() {
  while (p <= n && (c[p] == " " || c[p] == "\t" || c[p] == "\n" || c[p] == "\r")) p++
}

# Parses the value at p, at this depth of the path; on is whether the keys so far are the path's.
function parse(level, on,    start, type, key, target, first) {
  space()
  if (p > n) return fail()
  start = p
  target = on && level == depth
  if (c[p] == "{") {
    type = "object"
    p++
    space()
    if (c[p] == "}") p++
    else while (!error) {
      space()
      if (c[p] != "\"") return fail()
      first = p
      skip_string()
      key = on && level < depth && !error ? decode(first, p) : ""
      space()
      if (c[p] != ":") return fail()
      p++
      if (on && level < depth) current = key
      parse(level + 1, on && level < depth && (mode == "fields" ? key in field : key == keys[level + 1]))
      space()
      if (c[p] == ",") p++
      else if (c[p] == "}") { p++; break }
      else return fail()
    }
  } else if (c[p] == "[") {
    type = "array"
    p++
    space()
    if (target) elements = 0
    if (c[p] == "]") p++
    else while (!error) {
      space()
      first = p
      parse(level + 1, 0)
      if (target) { element_start[++elements] = first; element_end[elements] = p }
      space()
      if (c[p] == ",") p++
      else if (c[p] == "]") { p++; break }
      else return fail()
    }
  } else if (c[p] == "\"") {
    type = "string"
    skip_string()
  } else if (substr(doc, p, 4) == "true") {
    type = "true"
    p += 4
  } else if (substr(doc, p, 5) == "false") {
    type = "false"
    p += 5
  } else if (substr(doc, p, 4) == "null") {
    type = "null"
    p += 4
  } else {
    type = "number"
    while (p <= n && index("+-0123456789.eE", c[p])) p++
    if (substr(doc, start, p - start) !~ /^-?(0|[1-9][0-9]*)(\.[0-9]+)?([eE][-+]?[0-9]+)?$/) return fail()
  }
  if (target && !error && mode == "fields") {
    field_type[current] = type
    field_start[current] = start
    field_end[current] = p
  } else if (target && !error) {
    found = 1
    found_type = type
    found_start = start
    found_end = p
  }
}

# Moves p past the string that starts at p, checking its escapes.
function skip_string() {
  p++
  while (p <= n) {
    if (c[p] == "\"") { p++; return }
    if (c[p] == "\\") {
      if (p == n) return fail()
      if (index("\"\\/bfnrt", c[p + 1])) p += 2
      else if (c[p + 1] == "u" && substr(doc, p + 2, 4) ~ /^[0-9A-Fa-f][0-9A-Fa-f][0-9A-Fa-f][0-9A-Fa-f]$/) p += 6
      else return fail()
    } else if (c[p] < " ") {
      return fail()
    } else {
      p++
    }
  }
  fail()
}

# The string from first, its opening quote, to last, past its closing quote, decoded for printf %b: printed when emit
# is set, because building a long string piece by piece takes time that grows with the square of its length, and
# returned otherwise.
function decode(first, last, emit,    i, run, e, code, low) {
  decoded = ""
  emitting = emit
  run = first + 1
  for (i = first + 1; i < last - 1; i++) {
    if (c[i] != "\\") continue
    put(substr(doc, run, i - run))
    e = c[i + 1]
    if (e == "u") {
      code = hex4(i + 2)
      i += 5
      if (code >= 55296 && code < 56320 && c[i + 1] == "\\" && c[i + 2] == "u") {
        low = hex4(i + 3)
        if (low >= 56320 && low < 57344) {
          code = 65536 + (code - 55296) * 1024 + (low - 56320)
          i += 6
        }
      }
      if (code >= 55296 && code < 57344) code = 65533
      put(utf8(code))
    } else {
      # printf %b reads \\, \b, \f, \n, \r, and \t as backslash escapes too.
      put(e == "\"" || e == "/" ? e : "\\" e)
      i++
    }
    run = i + 1
  }
  put(substr(doc, run, last - 1 - run))
  return decoded
}

function put(s) {
  if (emitting) printf "%s", s
  else decoded = decoded s
}

function hex4(at) {
  return hex[c[at]] * 4096 + hex[c[at + 1]] * 256 + hex[c[at + 2]] * 16 + hex[c[at + 3]]
}

# A code point for printf %b: ASCII as itself, so that object keys written with \u escapes match the path, and
# anything else as the octal escapes of its UTF-8 bytes. NUL, which Bash strings cannot hold, is dropped.
function utf8(code) {
  if (code == 0) return ""
  if (code == 92) return "\\\\"
  if (code < 128) return sprintf("%c", code)
  if (code < 2048) return octal(192 + int(code / 64)) octal(128 + code % 64)
  if (code < 65536) return octal(224 + int(code / 4096)) octal(128 + int(code / 64) % 64) octal(128 + code % 64)
  return octal(240 + int(code / 262144)) octal(128 + int(code / 4096) % 64) octal(128 + int(code / 64) % 64) \
    octal(128 + code % 64)
}

function octal(byte) {
  return sprintf("\\0%03o", byte)
}

# Prints a value on one line: a string decoded, anything else as compact JSON.
function print_value(first, last) {
  if (c[first] == "\"") {
    decode(first, last, 1)
    printf "\n"
  } else {
    # Compact JSON goes through printf %b too, so its backslashes are doubled.
    percent_b = 1
    compact(first, last)
    percent_b = 0
    printf "\n"
  }
}

# Prints the JSON from first to last without the spaces between its tokens.
function compact(first, last,    i, start) {
  for (i = first; i < last; i++) {
    if (c[i] == " " || c[i] == "\t" || c[i] == "\n" || c[i] == "\r") continue
    if (c[i] != "\"") { printf "%s", c[i]; continue }
    p = i
    skip_string()
    start = i
    i = p - 1
    if (percent_b) printf "%s", double_backslashes(substr(doc, start, p - start))
    else printf "%s", substr(doc, start, p - start)
  }
}

function double_backslashes(s,    out, at) {
  out = ""
  while ((at = index(s, "\\")) > 0) {
    out = out substr(s, 1, at) "\\"
    s = substr(s, at + 1)
  }
  return out s
}
