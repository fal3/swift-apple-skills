# Xcode Build Diagnostics

Use [the workflow](SKILL.md) for a missing scheme, dependency failure, linker error or archive that fails only on CI. [Read an existing result bundle](examples/read-results.md) with Xcode 16+ and the optional [Python 3.9+ summary reader](examples/summarize_build.py). The reader consumes JSON on standard input. It never initiates a build.

Try “Find the earliest failing phase behind exit code 65 and tell me which experiment would distinguish the likely causes.”

See [activation examples](examples/prompts.md).
