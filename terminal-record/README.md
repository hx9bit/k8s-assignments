# terminal-record

Run `./terminal-record` on Linux with Bash and Python 3.11+. Work normally in
the new Bash shell, then type `exit` or press Ctrl-D. Each run creates a private
JSONL file in the starting directory, using the highest session number plus one.
Existing files are never overwritten.

```bash
./terminal-record
./terminal-record record -d ~/work-logs
./terminal-record record -f ~/work-logs/debug.jsonl
./terminal-record prompt session.1.jsonl session.2.jsonl > review.md
```

To review each assignment requirement against the recorded evidence, include
the assignment as inline text or a UTF-8 file. Both options leave logs unchanged.

```bash
./terminal-record prompt -a "Fix the parser and add tests" session.1.jsonl > review.md
./terminal-record prompt --assignment-file assignment.md session.1.jsonl session.2.jsonl > review.md
```

Pass logs in the order you want reviewed. The prompt includes the complete
logs and asks for evidence, an effort estimate with uncertainties, and concrete
improvements. Nothing is uploaded. Review and redact the file before sharing
it with an LLM. Shell commands, output and echoed input can contain secrets.
Use a private directory outside your repository for sensitive sessions.

Each command event has a UTC timestamp and Bash history text. Its result
includes elapsed seconds, exit code and combined terminal output with common
ANSI escapes removed. Output is buffered until the command ends. Very large
outputs can use significant memory. Redirected output is not visible.
Background output, nested shells and full-screen apps may be hard to interpret.

The shell loads ~/.bashrc, then uses PS0, PROMPT_COMMAND and in-memory history.
History filters are disabled, including leading-space exclusions. The recorder
unsets HISTFILE so this shell normally won't save commands to Bash history.
Changing these hooks or disabling history can interrupt recording.
Run the integration test with `python3 -B -m unittest`.
