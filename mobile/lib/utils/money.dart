// Formatting helpers for Indonesian Rupiah and friendly dates.
// Always formats Rupiah with dot thousands separator: "Rp 45.000".

String rupiah(int v, {bool compact = false}) {
  final abs = v.abs();
  if (compact && abs >= 1000000) {
    final m = abs / 1000000;
    final formatted = m.toStringAsFixed(m % 1 == 0 ? 0 : 1).replaceAll(".", ",");
    return "Rp ${formatted}jt";
  }
  if (compact && abs >= 1000) {
    final k = (abs / 1000).round();
    return "Rp ${k}rb";
  }
  final s = abs.toString();
  final buf = StringBuffer("Rp ");
  for (int i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write(".");
    buf.write(s[i]);
  }
  return buf.toString();
}

const List<String> _monthsFull = [
  "",
  "Januari",
  "Februari",
  "Maret",
  "April",
  "Mei",
  "Juni",
  "Juli",
  "Agustus",
  "September",
  "Oktober",
  "November",
  "Desember",
];

const List<String> _monthsShort = [
  "",
  "Jan",
  "Feb",
  "Mar",
  "Apr",
  "Mei",
  "Jun",
  "Jul",
  "Agu",
  "Sep",
  "Okt",
  "Nov",
  "Des",
];

String formatMonthYear(int year, int month) => "${_monthsFull[month]} $year";

String formatShortDate(DateTime dt) =>
    "${dt.day} ${_monthsShort[dt.month]} ${dt.year}";

String formatDayMonth(DateTime dt) => "${dt.day} ${_monthsShort[dt.month]}";

String formatTime(DateTime dt) {
  final hh = dt.hour.toString().padLeft(2, "0");
  final mm = dt.minute.toString().padLeft(2, "0");
  return "$hh.$mm";
}

String formatRelativeDay(DateTime dt, {DateTime? now}) {
  final ref = now ?? DateTime.now();
  final today = DateTime(ref.year, ref.month, ref.day);
  final target = DateTime(dt.year, dt.month, dt.day);
  final diff = today.difference(target).inDays;
  if (diff == 0) return "Hari ini";
  if (diff == 1) return "Kemarin";
  return formatShortDate(dt);
}

String greetingForHour(int hour) {
  if (hour >= 4 && hour < 11) return "Pagi";
  if (hour >= 11 && hour < 15) return "Siang";
  if (hour >= 15 && hour < 19) return "Sore";
  return "Malam";
}
