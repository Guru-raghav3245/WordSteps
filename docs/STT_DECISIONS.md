# WordSteps speech recognition: models, accuracy and latency

Last updated: 2026-12-09. Covers 23-24 October and 3-4 and 9 December 2026.

These are speech-to-text models, not LLMs.

## 1. Where things stand

**Goal:** students read aloud anything from 3-letter words to full sentences, with accurate and fast right/wrong feedback, without a large app or download.

| Target | Value | Status |
|---|---|---|
| Correct reading accepted | at least 90% (proposed) | Current model: 44% on 3-letter words |
| Wrong word accepted | **Dropped for words (owner, 9 Dec):** a similar-sounding wrong word may pass. Silence, noise and unrelated speech must still be rejected. Still proposed at most 5% for sentences. | Current sentence rule: 82% |
| Verdict after the child stops | under 0.7 s (proposed) | Estimated 0.55-0.6 s on the phone |
| Model download | under 100 MB (set by the owner) | Currently 50 MB |

- **In the app today:** `moonshine-streaming-tiny-Q8_0` (50 MB) through the `transcribe_cpp` Flutter plugin, on branch `revamp`. Not merged into `main`.
- **Main problem:** it is not accurate enough on short words.
- **Decision for word questions (9 Dec):** Vosk small-en restricted to the target word (plus "unknown"). 96% of correct words accepted on real recordings of adults (section 10). Not yet in the app.
- **Flutter (9 Dec):** `vosk_flutter_service` ran the word list correctly on an Android emulator and an iPhone simulator (section 10.10). iOS only builds with the plugin copied into the repo and its `Package.swift` removed. Not yet in WordSteps.
- **Not decided:** sentence questions (grammar untested on sentences). Not verified: live microphone, a real phone, app size, and the build under WordSteps' `use_frameworks!` Podfile.
- **No result here uses real children's speech.** Sections 3-6 use synthetic voices; section 10 uses real adult recordings.

## 2. Decision log

| Date | Decision | Why |
|---|---|---|
| 23 Oct | Look for an alternative to the phone's recognizer (`speech_to_text`) | Poor on Indian-accented speech: 5 of 30 sentences exact |
| 23-24 Oct | Choose Moonshine tiny | Good accuracy for its size on 30 sentences |
| 24 Oct | Use the `transcribe_cpp` plugin, not a custom wrapper of Moonshine's own runtime | Moonshine has no Flutter binding; the plugin works but offers no key-term biasing |
| 24 Oct | Build a POC (`../transcribe_poc`), then move it into the app (commit `8e524b1`) | Tested on the phone; no figures were recorded |
| 24 Oct | Ask consent before the 50 MB download; show progress | Owner's request |
| 24 Oct | No guardrails (silence trimming, repeat stripping, fuzzy matching) | No consistent gain, or accepted wrong answers |
| 3 Dec | iOS port: audio session fixes for text-to-speech after recording | Not yet verified by ear on a device |
| 4 Dec | Remove the 800 ms debounce; pass early on an exact partial match | Latency |
| 4 Dec | Gap between words 2.5 s, then 1 s, then 500 ms | Owner's request |
| 4 Dec | 3 tries per word in Read Mode, 1 in Listen Mode | Counter had been dead since February |
| 4 Dec | One verdict for both screen and score | The two rules disagreed |
| 4 Dec | Do not switch to Parakeet or Moonshine base | No better on 3-letter words |
| 4 Dec | Raise the download budget to under 100 MB | Owner's decision |
| 9 Dec | Stop treating "similar-sounding wrong word accepted" as a problem for word questions | Owner's priority is accepting correct words |
| 9 Dec | Use Vosk with a target-word-only list for word questions | 96% correct accepted on real recordings; noise and silence rejected (section 10) |
| 9 Dec | Do not fine-tune a model for now | The word list gets most of the gain with no training |
| 9 Dec | Do not use bigger Moonshine models for words | Only 45% to 54% on real recordings, and they cannot take a word list |
| 9 Dec | Do not add look-alike or confusers lists, or a confidence cut-off | They only reduce wrong-word acceptance, which is no longer a goal |
| 9 Dec | Plan: use `vosk_flutter_service`, copied into the repo with its iOS `Package.swift` removed; keep the 164 MB iOS binary out of git and fetch it with a hash check (proposed, not yet applied to WordSteps) | It is the only Vosk plugin with iOS; the published SPM manifest is broken; the binary comes from the author's GitHub |

The 4 December code changes were **uncommitted** when this was written. The 9 December work was testing only: no app code changed.

## 3. October: choosing a model

Test set: 30 sentences from `sentence_list.dart`, macOS Indian-English voices (Rishi, Aman, Tara) plus pink noise. WER is word error rate (lower is better); exact is sentences with every word right. Mac timings only.

| Engine | Size | WER | Exact |
|---|---|---|---|
| Android recognizer, default or `en-IN` | none | 31.9% | 5/30 |
| Whisper tiny.en | ~75 MB | 11.6% | 19/30 |
| Whisper base.en | ~150 MB | 2.9% | 27/30 |
| Vosk small-en, no word list (mixed US/UK/IN voices) | ~40 MB | 15.9% | 13/30 |
| Moonshine tiny, official runtime | 44 MB | 4.8% | 23/30 |
| Moonshine base, official runtime | 141 MB | 6.8% | 24/30 |
| Moonshine streaming tiny, `transcribe_cpp`, whole clip | 50 MB | 6.3% | 23/30 |
| Same, streaming 100 ms chunks | 50 MB | 120.8% | 0/30 |

The streaming failure was runaway repeated words; it may have been misuse of the API.

**Key-term biasing** (official runtime, streaming models only; not available in the plugin), WER / exact:

| Model | Size | No biasing | Default | Boost 3 |
|---|---|---|---|---|
| tiny | 45 MB | 9.2% / 20 | 5.3% / 25 | 4.3% / 27 |
| small | 142 MB | 6.8% / 24 | 4.8% / 26 | 4.3% / 27 |
| medium | 269 MB | 1.4% / 27 | 0.5% / 29 | 9.2% / 26 |

**Single words** (60 nouns of 3-8 letters):
- Current model: 41/60 exact; 3-letter words 4/10.
- The app's lenient rule accepted 48/60, including wrong words (van/man, doll/dole).
- Biasing did not help (tiny 44 to 43, small 48 to 48, medium 50 to 49, official runtime).

## 4. December: latency

**Before (from reading the code, not measured):** about 1.2 s plus decode = 0.4 s silence wait + 0.8 s app debounce. The mic was also off for 2.5 s between words.

**Changes:** debounce removed; partial results can pass (exact match) but never fail; one handler for every word; gap now 500 ms.

| Measurement | Result |
|---|---|
| Decode on the owner's phone (Android 16, CPU, 4 samples) | 136, 144, 180, 183 ms |
| Estimated end of speech to verdict | 0.55-0.6 s (0.4 s silence wait + decode) |
| Mic start, iOS simulator | first 150 ms; median 104 ms (95-232) |
| Mic start, Android emulator | first 55 ms; median 15 ms (9-20) |

The phone runs the model on its **CPU, not GPU**. The 0.4 s silence wait is now the largest part. Shortening it to 0.25-0.3 s is untried (the plugin's author measured more errors at 0.25 s).

## 5. December: 3-letter words, open transcription

800 clips: 80 of the app's 137 3-letter words, 5 voices (3 Indian, 1 US, 1 UK), clean and with noise, CPU. "Accepted" uses the app's matching rule.

| Model | Download | Accepted | Counting sound-alikes | Similar wrong word passed | Median decode, Mac |
|---|---|---|---|---|---|
| Moonshine streaming tiny Q8 (current) | 50 MB | 44% | 51% | 1% | 8 ms |
| Moonshine base Q8 | 77 MB | 43% | 50% | 2% | 8 ms |
| Parakeet CTC 110m Q4 | 90 MB | 39% | 45% | 1% | 11-12 ms |

Current model in detail: 41% exact; clean 48%, noisy 40%; Indian voices 42%, US/UK 47%; 16 of 80 words passed at least 8 times in 10. Extra silence around the word did not fix it (48-55% counting sound-alikes). Typical errors: sea/see, sum/some, gut/god, bus/boss, pan/fan.

The owner also reported very poor 3-letter accuracy on the phone. The phone could not confirm details: the app does not log what it heard, and the saved misses predate this model.

## 6. December: Vosk with a word list

The recognizer may only answer with listed words or "unknown". Same 800 clips.

| Model | Word list | Correct accepted | Similar wrong word passed |
|---|---|---|---|
| US small | target only | 97% | 53% |
| US small | target + similar words | 92% | 3% |
| US small | all 80 test words | 87% | 3% |
| Indian small | target only | 93% | 55% |
| Indian small | target + similar words | 87% | 3% |
| Indian small | all 80 test words | 79% | 2% |

**Condition on the 3% figures:** the word actually spoken was on the list. With it left off, wrong words passed 45% (US) and 42% (Indian). "Similar" meant one letter different, drawn from the 80 test words. Lists built from a large dictionary are untested. A confidence cut-off barely helped with target-only lists (still about 40%).

Sentences: 30 sentences x 3 Indian voices with noise. "Wrong" means the expected sentence had one word changed.

| Approach | Correct accepted | One wrong word passed |
|---|---|---|
| Current model, app's rule | 96% | **82%** |
| Current model, every word must match | 58% | 0% |
| Moonshine base, app's rule | 96% | 81% |
| Moonshine base, every word must match | 70% | 0% |
| Vosk US, target sentence only | 99% | 7% |
| Vosk US, all test words listed | 61% | 0% |
| Vosk Indian, target sentence only | 99% | 9% |
| Vosk Indian, all test words listed | 16% | 0% |

Download: US model 41 MB zipped (68 MB unpacked), Indian 38 MB (54 MB). Vosk finished about 1 ms after the audio ended on the Mac; phone speed is unmeasured, as is the engine's added app size. iOS support in the main Flutter plugin looked doubtful.

## 7. Size and compression

Models download separately; they are not inside the app package.

Publisher figures on LibriSpeech test-clean (adults reading sentences; says nothing about single words):

| Model | Download | WER |
|---|---|---|
| Moonshine streaming tiny Q8 (current) | 50 MB | 4.52% |
| Moonshine base Q8 | 77 MB | 3.26% |
| Whisper base.en Q4 / Q8 | 59 / 85 MB | 4.29% / 4.16% |
| Parakeet 110m Q4 / Q5 / Q8 | 90 / 101 / 135 MB | 2.53% / 2.47% / 2.43% |

- A smaller `moonshine-tiny-Q8_0` (35.5 MB) exists; accuracy untested.
- Whisper always processes a 30 s window, so it is likely slow on a phone CPU.
- Parakeet is CC-BY-4.0 and would need attribution.
- The 116 MB test build on the phone carries three processor architectures (about 84 MB of native code). A Play app bundle or split APKs avoid that.

Sources: [Parakeet](https://huggingface.co/handy-computer/parakeet-tdt_ctc-110m-gguf), [Whisper](https://huggingface.co/handy-computer/whisper-base.en-gguf), [Moonshine base](https://huggingface.co/handy-computer/moonshine-base-gguf), [current model](https://huggingface.co/handy-computer/moonshine-streaming-tiny-gguf), [Moonshine paper](https://arxiv.org/pdf/2410.15608), [child speech errors](https://arxiv.org/pdf/2502.08587).

## 8. Open problems and next steps

Problems in the app now:
- Sentences usually pass with a wrong word in them.
- 3-letter word accuracy is poor.
- A pause over 0.4 s mid-sentence can use up one of the three tries; so can background noise.
- A temporary timing log is still in `speech_recog.dart`.
- The heard text is not logged, so real failures cannot be analysed.

Next, in order:
1. Build similar-word lists from a large dictionary; retest with wrong words chosen independently of the lists.
2. Check the Vosk Flutter plugin on Android and iOS.
3. Record about 50 words and 10 sentences from a few students, with parental consent.
4. Replace the engine only if the targets in section 1 are met.
5. If Vosk fails, consider sound-by-sound (phoneme) scoring of the target word.

Not tried: Whisper base.en in `transcribe_cpp`, Parakeet Q8, `moonshine-tiny`, GPU decoding on a phone.

**Update 9 Dec:** step 1 is no longer needed for words (section 10), and step 2 is done for both platforms in a proof of concept (section 10.10). Next: apply the plugin to WordSteps (vendored, see 10.10), check the build under `use_frameworks!`, and test the live microphone on a real phone, including noisy clips. Step 3 (recordings from students) and a decision on sentences remain.

## 9. How to reproduce

The test scripts and audio were in temporary folders and are **not in the repository**.

- **Voices:** macOS `say` (Rishi, Aman, Tara; Samantha and Daniel for the 800-clip set).
- **Noise:** `ffmpeg anoisesrc=c=pink:a=0.02`, mixed with the speech.
- **Padding:** 300 ms before and 250 ms after single words.
- **Words:** `english_words` nouns of the length under test, minus the app's banned words; seeded random sample.
- **Engines:** Python `transcribe_cpp` (0.4.1 in October, 0.5.2 in December) and `vosk` 0.3.44. The Flutter plugin (0.1.3) may pin a different engine version.
- **Scoring:** lowercase, strip punctuation. App rule for words: exact, contains, or bigram similarity above 0.6.
- **October Android recognizer harness:** described in `CLAUDE.md`.

## 10. December 9: real recordings of single words

**Why:** every earlier figure used synthetic voices. This section re-tests on real human recordings. No child's speech was used, and nothing was trained or fine-tuned: models ran as published.

### 10.1 Datasets considered

Nothing found is Indian-accented children saying isolated words.

| Dataset | Size | Verdict |
|---|---|---|
| MLCommons `ml_spoken_words`, English | 24 GB (test split 3.5 GB) | **Used.** Isolated words cut from Common Voice, CC BY 4.0, label in the filename. Adults; no accent or age data. |
| `mispeech/speechocean762` | 0.64 GB | Downloaded, **not used.** 5,000 sentences from 250 Mandarin-L1 speakers, half children; no word timestamps. |
| CHILDES-Aligned (`MagicLuke`) | 69+ GB | Not requested. Gated (manual approval), non-commercial licence, mostly US/UK young children. Best match for real child speech. |
| HiACC (Zenodo) | 0.5 GB | Not downloaded. Hinglish adults and children, sentences, CC BY 4.0. |
| Svarah (`ai4bharat`) | 1.1 GB | Not downloaded. Indian-accented adults, sentences, gated. |
| NPTEL2020 | 1.1 TB | Rejected. Lectures, noisy transcripts. |
| `Gbssreejith/indian-english-voice` | 1.1 GB | Rejected. Adult banking and Wikipedia sentences, no licence, empty card. |
| Others (MonsoonASR en-IN, CSLU Kids, CMU Kids, Speech Commands) | | Skipped: sentences, paid licences or only 35 words. |

### 10.2 Test set

- **Words:** 60 nouns, 10 each of 3-8 letters, from `english_words` minus banned words (seed 1). Regenerated, so probably **not identical** to the October set.
- **Clips:** up to 10 random clips per word from the 12 MSWC English test shards: **566 clips**. Some words have fewer than 10 (aide, hostage, listener have 3 in total). All 60 words are present.
- **Speakers:** adult Common Voice contributors; accent and age unknown; few speakers per word.
- **Audio:** Opus converted to 16 kHz mono WAV. Scoring: exact match after lowercase and stripping punctuation.

### 10.3 Open recognition (no word list)

| Engine | Size | Exact (of 566) |
|---|---|---|
| Vosk small-en (US) | ~40 MB | 267 (47.2%) |
| Moonshine streaming tiny Q8 | 50 MB | 255 (45.1%) |
| Moonshine streaming small Q8 | 199 MB | 298 (52.7%) |
| Moonshine streaming medium Q8 | 296 MB | 307 (54.2%) |

By word length (exact):

| Length | Vosk | Moon tiny | Moon small | Moon medium |
|---|---|---|---|---|
| 3 | 26/100 | 24 | 31 | 36 |
| 4 | 38/93 | 31 | 42 | 42 |
| 5 | 35/97 | 35 | 38 | 44 |
| 6 | 49/100 | 45 | 59 | 54 |
| 7 | 54/87 | 56 | 60 | 61 |
| 8 | 65/89 | 64 | 68 | 70 |

- The real-speech results match the synthetic ones in shape (short words worst), but Moonshine tiny's lead over Vosk on synthetic words (41/60 vs 36/60) disappears.
- The engines fail on mostly different clips (tiny vs Vosk: 209 both right, 46 Moonshine only, 58 Vosk only, 253 neither).
- The same words fail everywhere: shore ("sure"), tea, tide ("tied"), affair ("fair"), bid, genre, jet, array.
- A bigger model helps only modestly: 45% to 54% for 6x the size.
- Dropping a leading "the" or "a" from Vosk's output gains only 5 clips (267 to 272).

### 10.4 Vosk with a word list (US small model, 566 clips)

| Word list | Correct accepted | Random wrong word accepted |
|---|---|---|
| None (open) | 47.2% | n/a |
| **A: target only** | **96.1%** | 5.3% |
| B: target + 5 spelling look-alikes | 85.0% | 3.0% |

By length, A / B: 3 letters 90 / 72; 4: 89 / 74; 5: 93 / 86; 6: 98 / 83; 7: 85 / 77; 8: 89 / 89.

### 10.5 Wrong words that sound like the target (1,102 clips)

For each target, the wrong words the engines actually produced (Vosk and Moonshine medium: sure for shore, fair for affair, tied for tide) were found in MSWC (up to 10 clips each, 146 target/confuser pairs) and graded against the target's word list.

| Word list | Wrong word accepted |
|---|---|
| A: target only | **50.3%** |
| B: target + 5 spelling look-alikes | 29.9% |
| C: target + its observed confusers | 2.4% (correct accepted drops to 68.5% on those targets) |

Most-accepted under A: tennis<-dennis, tide<-tied, shore<-shaw, gas<-yes, line<-wine (all 10 of 10). Option C is optimistic: its confusers came from the same data pool, so it does nothing for mistakes not seen.

### 10.6 Hybrid: open decode first, word list as a rescue

Accept if the open decode matches; otherwise accept if the word-list decode returns the target with confidence at or above a cut-off.

| Rescue list | Cut-off | Correct accepted | Wrong accepted (real confusions) |
|---|---|---|---|
| (open decode only) | | 47.3% | 0.5% |
| Observed confusers | none | 70.8% | 2.6% |
| Observed confusers | 0.9 | 63.4% | 1.3% |
| Spelling look-alikes | none | 85.5% | 30.2% |
| Spelling look-alikes | 0.9 | 76.7% | 22.1% |

Almost all accepted results have confidence 1.0 (median 1.00), so a cut-off barely separates right from wrong.

### 10.7 Silence, noise and unrelated speech under list A

| Input | Accepted as the target |
|---|---|
| Digital silence, 2 s | 0/60 |
| Quiet noise (a=0.002) | 0/60 |
| Pink noise a=0.02 / a=0.1 | 0/60 / 0/60 |
| White noise a=0.05 / a=0.5 | 0/60 / 0/60 |
| 40 child sentences (speechocean762, ages 6-12), no target word in them | 1/2,398 (0.04%) |

Under A, correct words accepted were 545/566 (96.3%). A confidence cut-off of 0.9 removes the one false accept but costs 3 points of correct words (92.9%), so it is not worth adding.

### 10.8 Decision and limits

**Decision:** word questions use Vosk restricted to the target word (list A). The owner's priority is accepting correct words, and a similar-sounding wrong word passing is acceptable. Look-alike lists, confusers lists, the hybrid, a confidence cut-off, bigger Moonshine models and fine-tuning were all set aside.

**Limits:**
- Adults reading words, not children. No accent or age labels.
- Synthetic noise, not real rooms or phone microphones.
- Whole-clip decoding, not live streaming from the mic.
- Few speakers per word, 10 clips per word, single runs.
- US small model only; the Indian small model was not run on these clips.
- Sentences were not tested here.
- Whether Vosk runs in Flutter on Android and iOS, its added app size, and phone speed are unchecked.

### 10.9 Reproduction (9 Dec)

Scripts and data were in the session scratchpad (`/private/tmp/claude-501/s/170900139801/scratchpad/`) and are **not in the repository**.
- **Models:** Vosk `vosk-model-small-en-us-0.15`; Moonshine GGUFs `moonshine-streaming-{tiny,small,medium}-Q8_0` from `handy-computer/*-gguf` on Hugging Face (SHA-256 checked against the Hub listing). Python `transcribe_cpp` 0.6.0, `vosk` 0.3.44.
- **Data:** MSWC `data/opus/en/test/audio/{0..11}.tar.gz`; clip labels are the part of the filename before `_common_voice_en_`.
- **Word list:** `english_words` nouns, `random.seed(1)`, 10 per length 3-8, banned words removed.
- **Sampling:** reservoir sampling (seed 1), up to 10 clips per word.
- **Word list grammar:** `KaldiRecognizer(model, 16000, json.dumps([target, "[unk]"]))`. Confidence from `SetWords(True)`.
- **Look-alikes:** smallest edit distance among dictionary nouns of 3-8 letters in Vosk's vocabulary, tie-break by character similarity.
- **Noise:** NumPy pink and white noise at the stated peak amplitudes.

### 10.10 Vosk in Flutter: proof of concept (9 Dec)

**Packages on pub.dev** (checked 9 Dec):

| Package | Platforms | Last release | Verdict |
|---|---|---|---|
| `vosk_flutter` 0.3.48 | Android, Linux, Windows | Apr 2023 | No iOS; Dart SDK constraint below 3.0 |
| `vosk_flutter_2` 1.0.5 | Android | Oct 2023 | No iOS |
| `vosk_flutter_service` 0.1.3 | Android, iOS, macOS, Linux, Windows, web | Sep 2026 | The only candidate. 5 likes, about 1,100 downloads a month, one maintainer. The upstream `alphacep/vosk-flutter` has not been updated since 2023. |

`vosk_flutter_service` needs Flutter 3.47 or later and `permission_handler` ^13 (WordSteps has ^12.0.1). `createRecognizer(model, sampleRate, grammar: [...])` is supported; on iOS the Swift code calls `vosk_recognizer_new_grm` with the list as JSON. It also has a microphone `SpeechService` on Android and iOS (AVAudioEngine); not tested.

**The POC** lives at `../vosk_poc` (outside the repo). It loads the US small model from an asset zip, then for each of 20 bundled MSWC clips builds a recognizer with grammar `[target, "[unk]"]` and feeds the PCM through `acceptWaveformBytes`: 14 correct-word clips and 6 clips played against an unrelated target.

| | Android 15 emulator (arm64) | iPhone 17 simulator (iOS 26.5) |
|---|---|---|
| Correct words accepted | 13/14 | 13/14 |
| Wrong-word clips accepted | 0/6 | 0/6 |
| Decode per clip, median / max | 11 / 18 ms | 14-15 / 25-27 ms |
| Model unpack + load | 0.9 s | 0.3-0.7 s |

The one miss on both (tea, empty result) matches the Python results. Emulator timings run at host speed and are not phone numbers (Moonshine tiny took 136-183 ms on the owner's phone).

**Problems found and fixes**
- **iOS Swift Package Manager is broken in 0.1.3.** Flutter 3.47 builds plugins that ship a `Package.swift` through SPM. This plugin's manifest is a single Swift target with no link to `vosk.xcframework` and no C header target (its changelog claims 0.1.2 fixed this), so the build fails with "Cannot find 'vosk_model_new' in scope".
- **Fix that worked:** copy the plugin into the repo (path dependency) and delete `ios/vosk_flutter_service/Package.swift`. Flutter then falls back to the podspec, as it already does for `flutter_tts`. Checked with `flutter_tts` in the project: `Podfile.lock` listed both as pods and the build took 15 s. Turning SPM off for the whole app also works but would move every other plugin back to CocoaPods.
- **Not checked:** this under WordSteps' Podfile (`use_frameworks!`, `use_modular_headers!`, iOS 16.0), and alongside `transcribe_cpp`. WordSteps currently uses SPM for `transcribe_cpp`, `permission_handler_apple`, `share_plus`, `shared_preferences_foundation`, `url_launcher_ios` and `flutter_local_notifications`, and CocoaPods only for `flutter_tts`.
- **Android:** needs `compileSdk = 37` (`permission_handler`). The plugin uses `com.alphacephei:vosk-android:0.3.75` from Maven Central (13.5 MB AAR, several CPU architectures).
- **iOS binary:** `dart run vosk_flutter_service install -t ios` downloads Vosk 0.3.45 from the plugin author's own GitHub release (`dhia-bechattaoui/vosk-flutter-service`, v0.0.6) into the pub cache: 164 MB on disk, covering device (arm64, armv7, armv7s) and simulator (arm64, x86_64). SHA-256 of `libvosk.a`: device slice `a6705b01390ec42a33f4f3b83ac4f2d760d74bf15e5a82cf7ea1710aca1115f9`, simulator slice `7933cf4794fad8f066de78ed1b6f70797b41ce3f43b5944e151c6a1f6c08d76c`. Android and iOS therefore run different Vosk versions (0.3.75 and 0.3.45); both gave the same answers. Plan: keep the framework out of git and fetch it with a hash check.
- **Machine setup:** Flutter's saved `jdk-dir` pointed to a removed Homebrew JDK (`/opt/homebrew/Cellar/openjdk@17/17.0.19/...`), so every Android Gradle build failed with "JAVA_HOME is set to an invalid directory". It was changed to `/opt/homebrew/opt/openjdk@17/libexec/openjdk.jdk/Contents/Home` with `flutter config --jdk-dir`. The first iOS `pod install` took 901 s (one-off CocoaPods setup); later runs 0.4 s.

**Not tested:** live microphone input, the plugin's `SpeechService`, a real Android or iOS device, shipped app size on either platform, whether Vosk and `transcribe_cpp` can share the microphone, and the build inside WordSteps.
