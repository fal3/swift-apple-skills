# Measure skill selection separately from implementation

Every skill has examples under **Should activate** and **Should not activate**. The scorer takes the first quoted bullet in each section, generating two checks per skill. An inclusion expects that skill as the single best match. An exclusion allows another skill or no match. It only tests whether the named skill stayed out of scope.

For requests where choosing *any* other guide would be a mistake, use
[`tests/routing_regressions.json`](../tests/routing_regressions.json). Each case
requires an exact skill name or `null` for no selection. For example, a legacy
recognizer callback on iOS 16 should yield `null`, while adding an iOS 26
SpeechAnalyzer path to the same app should select the speech skill.

## 1. Export without labels

Use Ruby with its standard JSON and YAML libraries from the repository root.

```bash
ruby scripts/check_routes.rb
ruby tests/test_routes.rb
work="$(mktemp -d)"
ruby scripts/check_routes.rb --export > "$work/swift-routing-input.json"
```

The exported catalog contains the skill names and descriptions. Each case has a stable prompt hash and the request text. The expected skill and polarity are absent. Avoid showing the scorer, skill folders, expected labels or earlier answers to the selector.

## 2. Observe one decision per prompt

Use a fresh context per prompt, with the same catalog and settings throughout. For a classifier experiment use this instruction.

> Select the one most applicable skill for the request, or none if none applies. Respect exclusions, including unrelated questions and tasks that lack the evidence a skill needs. Classify using only the descriptions. Return JSON with skill.

For a host test, install exactly the intended catalog in a disposable environment. Submit each prompt without naming a skill. Record the first skill the host actually loads. If the host gives no evidence of activation, mark that run unobserved and report the missing coverage. A model predicting a name cannot prove the host loaded it.

Save a JSON object mapping every exported case ID to one exact catalog name or JSON `null` for an observed abstention. A minimal illustration follows. Use the actual IDs from the export.

```json
{
  "example-id-a": "swift-concurrency-migration",
  "example-id-b": null
}
```

### Optional local experiment

The [Python 3.9+ runner](../scripts/route_local.py) uses an existing local Ollama server on loopback. Supply an installed model with structured JSON output and an 8,192-token context. It sends the exported skill descriptions and prompts to that server. It makes no downloads. Use only a trusted local server, a local model and public inputs. The second pass can discard a poor selection. It never chooses a replacement.

```bash
model=qwen3.8:latest
python3 scripts/route_local.py "$model" < "$work/swift-routing-input.json" > "$work/first.json"
python3 scripts/route_local.py "$model" --review "$work/first.json" \
  < "$work/swift-routing-input.json" > "$work/checked.json"
ruby scripts/check_routes.rb --score "$work/first.json"
ruby scripts/check_routes.rb --score "$work/checked.json"
```

One local trial on December 14, 2026 used Qwen 27.3B (`qwen3.8:latest`, digest prefix `22130167c4c2`) with temperature zero and thinking disabled. The initial descriptions scored 18/18 inclusions and 15/18 exclusions. After clarifying three descriptions, the single-pass selector scored **18/18 and 16/18** on unchanged prompts. It confused a use-after-free crash with retention and a predicate with a schema migration. Checking each proposed skill against its description removed both false matches and kept every positive, for **18/18 and 18/18**. This extra pass costs a request per proposed selection. These prompts informed the edits and are a regression set. Use fresh prompts for independent evaluation.

## 3. Score and investigate

```bash
ruby scripts/check_routes.rb --score predictions.json
```

Missing or extra IDs and unknown skill names are errors. Wrong choices return a nonzero exit code with the affected prompts. Report the revision, host or model, inclusion and exclusion counts, and any misses. Compare on identical prompts before revising descriptions. Add independent cases before claiming a change generalizes.

## 4. Check exact decisions

Use `--exact` for **both** export and scoring. The normal suite keeps its
original case IDs. Check the first pass before trying the optional review.

```bash
ruby scripts/check_routes.rb --exact --export > "$work/exact-input.json"
python3 scripts/route_local.py "$model" < "$work/exact-input.json" > "$work/exact-first.json"
ruby scripts/check_routes.rb --exact --score "$work/exact-first.json"
```

CI checks fixture structure and scorer behavior without a model or credentials. It also runs a separate [Swift 6 compile and cancellation exercise](../skills/swift-concurrency-migration/examples/walkthrough.md). Correct selection alone says nothing about whether generated code works.
