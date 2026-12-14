# Contributing

This collection provides Swift and Apple development guidance for coding agents. Read [AGENTS.md](AGENTS.md) before making changes.

## Guidelines

1. **Fork and Pull Request**: Fork the repository, make your changes, and submit a pull request with a clear description of what you've added or fixed.

2. **Code Standards**: Ensure all code examples and snippets follow Apple's Swift and iOS development guidelines. Use proper Swift conventions and best practices.

3. **Documentation**: Update SKILL.md and README.md files as necessary to reflect changes. Provide clear, concise instructions and examples.

4. **Testing**: Test your examples and code snippets to ensure they work correctly and demonstrate best practices. State the minimum Swift, Xcode, and platform versions required by version-specific APIs.

5. **New Skills**: Use a lowercase kebab-case directory name. Include `SKILL.md` frontmatter with only `name` and a trigger-rich `description`, a user-facing `README.md`, optional host UI metadata in `agents/openai.yaml`, and practical content in `examples/`, `docs/`, or `references/`.

6. **Repository Indexes**: When adding, removing, or renaming a skill, update the inventories or structural guidance in `AGENTS.md`, `CLAUDE.md`, `CODEX.md`, and `README.md`, plus plugin metadata when relevant.

7. **Compatibility**: Do not rename a published skill directory without documenting a migration path for existing installations and references.

8. **Host independence**: Keep core procedures usable by any agent with file access. Put host-specific setup in [the compatibility guide](docs/agent-compatibility.md). Keep each skill's `name` equal to its folder name, lowercased.

9. **Issues**: Report bugs or suggest features via GitHub issues.

10. **Validation**: Run `python3 -m unittest discover -s tests -p 'test_*.py'`, `ruby scripts/validate_skills.rb`, and `git diff --check` before submitting. Check [routing fixtures and scoring](docs/routing.md) with `ruby scripts/check_routes.rb` and `ruby tests/test_routes.rb`. Run `bash scripts/typecheck_examples.sh` when Swift examples change and `bash scripts/check_concurrency_demo.sh` for the cancellation walkthrough. For Lottie playback, `bash scripts/check_lottie.sh` downloads the official 4.3.1 and 4.3.2 binaries, verifies their [Swift package checksums](https://github.com/airbnb/lottie-spm/blob/4.3.2/Package.swift), and checks both sides of the minimum version on the iOS 15 simulator target. Apple example checks require the declared Apple toolchain; installer tests run on Python 3.9 or later on macOS, Linux, and Windows.

For a new or changed skill, try its matching and unrelated prompts in an available coding agent. Report which host you tried and whether the skill was discovered and activated. Structural validation alone does not establish host behavior.

## Legacy speech check

Run `bash scripts/check_legacy_speech.sh` on macOS with Xcode 26 or later.
It supplies simulated authorization decisions to the iOS 16 fallback,
including a reply from a detached task. It does not show a permission
prompt, start recognition or access the microphone.

## SwiftUI behavior checks

Use Xcode 27.2 or later with the matching iOS 27 simulator runtimes. Each
command creates and removes its own simulator. The test host builds the
editor and recovery panel directly from the skill directories. It generates
a short silent clip locally and makes no recordings.

```bash
bash scripts/check_apple_flows.sh duo
bash scripts/check_apple_flows.sh ipad
bash scripts/check_apple_flows.sh voiceover
```

The Duo check uses simulated hinge changes when available in Xcode 27.3
and measured width changes on the outer display on older toolchains.
The iPad checks switch between one and two panes, activate Retry twice at
the largest text size and audit the labels, hit regions and text clipping.
The separate `voiceover` command runs only the spoken-order test and requires
the service to work. Local `ipad` runs require it too. On GitHub with Xcode
27.2 the iPad job reports a skip if the service both returns no speech and
rejects navigation on unrelated native controls. Speech failures on the
recovery panel always fail the test. An accessibility audit cannot prove
spoken order. Keep physical checks in the
[Duo verification matrix](skills/iphone-duo-design/references/verification.md).
