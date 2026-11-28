# Prints NAME with spaces in a row made one, shortened to LENGTH Unicode code points, ELLIPSIS included, to end with
# ELLIPSIS, cutting at the last space, hyphen, underscore, or slash in its second half, else in the middle of a word.
# It fails when LENGTH is not a whole number longer than ELLIPSIS. Run in the C locale, it counts the UTF-8 bytes that
# do not continue a character, so it works the same in every POSIX awk.
function chars(s, out,    i, k, b) {
  k = 0
  for (i = 1; i <= length(s); i++) {
    b = substr(s, i, 1)
    if (k > 0 && b >= "\200" && b < "\300") out[k] = out[k] b
    else out[++k] = b
  }
  return k
}
BEGIN {
  n = ENVIRON["LENGTH"]
  if (n !~ /^[0-9]+$/ || n + 0 <= chars(ENVIRON["ELLIPSIS"], e)) exit 1
  name = ENVIRON["NAME"]
  gsub(/[ \t\n\r\f\v]+/, " ", name)
  sub(/^ /, "", name)
  sub(/ $/, "", name)
  count = chars(name, c)
  if (count <= n + 0) { print name; exit }
  head = n - chars(ENVIRON["ELLIPSIS"], e)
  cut = head
  for (j = head - 1; j >= int((head + 1) / 2); j--)
    if (c[j + 1] == " " || c[j + 1] == "-" || c[j + 1] == "_" || c[j + 1] == "/") { cut = j; break }
  out = ""
  for (j = 1; j <= cut; j++) out = out c[j]
  sub(/[ \t\n\r\f\v_\/:,.-]+$/, "", out)
  print out ENVIRON["ELLIPSIS"]
}
