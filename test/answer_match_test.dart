import 'package:flutter_test/flutter_test.dart';
import 'package:word_app/questions/answer_match.dart';

void main() {
  test('partial results pass only on an exact match and never fail', () {
    expect(judge('Cat.', 'cat', isFinal: false), Verdict.correct);
    expect(judge('cats', 'cat', isFinal: false), Verdict.pending);
    expect(judge('the', 'the cat sat', isFinal: false), Verdict.pending);
    expect(judge('dog', 'cat', isFinal: false), Verdict.pending);
  });

  test('final results use the lenient match', () {
    expect(judge('cats', 'cat', isFinal: true), Verdict.correct);
    expect(judge('dog', 'cat', isFinal: true), Verdict.wrong);
    expect(judge(' . ', 'cat', isFinal: true), Verdict.pending);
  });
}
