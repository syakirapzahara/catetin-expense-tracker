// Format a rupiah integer as "Rp1.250.000". Shared so screens and widgets
// format money the same way.
String rupiah(int v) {
  final s = v.abs().toString();
  final buf = StringBuffer("Rp");
  for (int i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write(".");
    buf.write(s[i]);
  }
  return buf.toString();
}
