import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:word_app/models/word_game_state.dart';
import 'package:word_app/questions/content_type.dart';
import 'package:word_app/questions/word_generator.dart';

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
  });

  final start = WordGameState(correctWord: 'cat', options: const []);
  const type = ContentType.wordLength3;

  test('Read mode: same word for two misses, third miss is recorded and moves on', () {
    final game = WordGameService();
    var s = start;
    for (var i = 1; i <= 2; i++) {
      s = game.handleAnswer(s, 'dog', type, correct: false, maxAttempts: 3);
      expect([s.correctWord, s.incorrectAttempts, s.answeredQuestions.length], ['cat', i, 0]);
    }
    s = game.handleAnswer(s, 'dog', type, correct: false, maxAttempts: 3);
    expect(s.incorrectAttempts, 0);
    expect(s.answeredQuestions, ['cat']);
    expect(s.answeredCorrectly, [false]);
  });

  test('the caller verdict wins, so a leniently accepted answer is not scored as a miss', () {
    final s = WordGameService().handleAnswer(start, 'cats', type, correct: true, maxAttempts: 3);
    expect(s.answeredCorrectly, [true]);
  });

  test('Listen mode: one try', () {
    final s = WordGameService().handleAnswer(start, 'dog', type);
    expect(s.answeredCorrectly, [false]);
  });
}
