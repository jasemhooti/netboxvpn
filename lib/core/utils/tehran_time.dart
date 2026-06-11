/// تبدیل زمان UTC به وقت تهران (UTC+3:30)
/// استفاده: tehranFromIso(isoString)  یا  dateTime.tehranFormatted

const Duration _tehranOffset = Duration(hours: 3, minutes: 30);

extension TehranTime on DateTime {
  /// تبدیل به وقت تهران
  DateTime get toTehran {
    final utc = isUtc ? this : toUtc();
    return utc.add(_tehranOffset);
  }

  /// فرمت کامل: 1404-03-15 10:30
  String get tehranFormatted {
    final t = toTehran;
    final y  = t.year.toString();
    final mo = t.month.toString().padLeft(2, '0');
    final d  = t.day.toString().padLeft(2, '0');
    final h  = t.hour.toString().padLeft(2, '0');
    final mi = t.minute.toString().padLeft(2, '0');
    return '$y-$mo-$d $h:$mi';
  }

  /// فقط تاریخ: 1404-03-15
  String get tehranDateOnly {
    final t = toTehran;
    return '${t.year}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';
  }
}

/// تبدیل رشته ISO به وقت تهران با خروجی متنی
/// اگر رشته با 'Z' تموم نشه، UTC فرض می‌کنه
String tehranFromIso(String? iso, {bool dateOnly = false}) {
  if (iso == null || iso.isEmpty) return '—';
  try {
    final s = (iso.endsWith('Z') || iso.contains('+')) ? iso : '${iso}Z';
    final dt = DateTime.parse(s);
    return dateOnly ? dt.tehranDateOnly : dt.tehranFormatted;
  } catch (_) {
    return iso;
  }
}
