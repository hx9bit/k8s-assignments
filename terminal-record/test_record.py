import json
import os
from pathlib import Path
import subprocess
import tempfile
import unittest

PROGRAM = Path(__file__).resolve().with_name("terminal-record")


class TestRecorder(unittest.TestCase):
    def test_sessions(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            env = dict(os.environ, HOME=tmp, TERM="dumb")
            (root / ".bashrc").write_text("PS1='ready> '\n")

            def run(*args):
                return subprocess.run(args, cwd=root, env=env, capture_output=True,
                                      text=True, timeout=5)

            # Wait for the interactive prompt before sending any input.
            import pty
            import select
            def session(*args, expected=0):
                master, slave = pty.openpty()
                with subprocess.Popen([PROGRAM, *args], cwd=root, env=env, stdin=slave,
                                      stdout=slave, stderr=slave) as proc:
                    os.close(slave)
                    try:
                        if expected:
                            self.assertEqual(proc.wait(timeout=4), expected)
                            return
                        screen = b""
                        while b"ready> " not in screen:
                            self.assertTrue(select.select([master], [], [], 4)[0])
                            screen += os.read(master, 4096)
                        os.write(master, b"echo hello >&2\nfalse\nread -s -p secret value\n")
                        while not screen.endswith(b"secret"):
                            self.assertTrue(select.select([master], [], [], 2)[0], screen)
                            screen += os.read(master, 4096)
                        os.write(master, b"hidden\n")
                        screen = b""
                        while b"ready> " not in screen:
                            self.assertTrue(select.select([master], [], [], 2)[0], screen)
                            screen += os.read(master, 4096)
                        os.write(master, b"exit 0\n")
                        self.assertEqual(proc.wait(timeout=4), 0)
                    finally:
                        os.close(master)
                        if proc.poll() is None:
                            proc.kill()

            session()
            first = root / "session.1.jsonl"
            original = first.read_text()
            self.assertNotIn("hidden", original)
            rows = [json.loads(line) for line in original.splitlines()]
            self.assertEqual(rows[1]["command"], "echo hello >&2")
            self.assertEqual(rows[2]["output"], "hello\n")
            self.assertEqual(rows[4]["exit_code"], 1)
            session()
            second = root / "session.2.jsonl"
            self.assertTrue(second.exists())
            session("record", "-f", first, expected=2)
            session("record", "-d", "nested/logs")
            self.assertTrue((root / "nested/logs/session.1.jsonl").exists())
            self.assertEqual(first.read_text(), original)
            review = run(PROGRAM, "prompt", first, second)
            self.assertEqual(review.returncode, 0)
            self.assertEqual(review.stdout.count("echo hello >&2"), 2)

    def test_assignment(self):
        with tempfile.TemporaryDirectory() as tmp:
            log = Path(tmp) / "session.1.jsonl"
            log.write_text('{}\n')
            file = Path(tmp) / "assignment.md"
            task = "Fix the parser.\nAdd tests."
            file.write_text(task)

            def review(*args):
                return subprocess.run([PROGRAM, "prompt", *args, log],
                                      capture_output=True, text=True)

            inline = review("-a", task)
            self.assertEqual(inline.returncode, 0)
            self.assertIn(task, inline.stdout)
            self.assertLess(inline.stdout.index(task), inline.stdout.index("Session 1"))
            self.assertEqual(inline.stdout, review("--assignment-file", file).stdout)
            self.assertEqual(review("-a", task, "--assignment-file", file).returncode, 2)
            self.assertEqual(review("-a", " ").returncode, 2)
