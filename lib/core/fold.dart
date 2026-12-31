/// Arama için sadeleştirir: "Räikkönen" → "raikkonen", "Şanghay" → "sanghay".
String fold(String s) {
  const from = 'ığüşöçäàáãâåéèêíîïóôõøúñý';
  const to = 'igusocaaaaaaeeeiiioooouny';
  final lower = s.replaceAll('İ', 'i').replaceAll('I', 'i').toLowerCase();
  final out = StringBuffer();
  for (final c in lower.split('')) {
    final i = from.indexOf(c);
    out.write(i < 0 ? c : to[i]);
  }
  return out.toString();
}
