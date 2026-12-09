import 'package:string_similarity/string_similarity.dart';

enum Verdict { correct, wrong, pending }

String _normalize(String s) => s.toLowerCase().replaceAll(RegExp(r'[^\w\s]'), '').trim();

/// Judges recognized speech against the target. A partial guess (speaker may still be talking) can only
/// pass, and only on an exact match; the lenient match and "wrong" are reserved for final results.
Verdict judge(String heard, String target, {required bool isFinal}) {
  final h = _normalize(heard), t = _normalize(target);
  if (h.isEmpty) return Verdict.pending;
  if (h == t) return Verdict.correct;
  if (!isFinal) return Verdict.pending;
  return h.contains(t) || h.similarityTo(t) > 0.6 ? Verdict.correct : Verdict.wrong;
}
