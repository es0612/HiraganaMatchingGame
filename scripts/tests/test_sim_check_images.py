"""scripts/sim-check-images.py の取り出し部分のテスト。

実行: python3 -I -m unittest discover -s scripts/tests
"""

import base64
import importlib.util
import pathlib
import unittest

_SCRIPT = pathlib.Path(__file__).resolve().parents[1] / "sim-check-images.py"
_spec = importlib.util.spec_from_file_location("sim_check_images", _SCRIPT)
sim = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(sim)


def block(name, data, stamp="2026-12-19T13:06:21.1234567Z ", width=4):
    b = base64.b64encode(data).decode()
    lines = [f"{stamp}SIMCHECK-IMG-BEGIN {name}"]
    lines += [f"{stamp}{b[i:i + width]}" for i in range(0, len(b), width)]
    lines.append(f"{stamp}SIMCHECK-IMG-END")
    return "\n".join(lines)


class ExtractTests(unittest.TestCase):
    def test_strips_timestamps_and_joins_lines(self):
        self.assertEqual(sim.extract(block("launch.png", b"\xff\xd8abc")), [("launch.png", b"\xff\xd8abc")])

    def test_several_images_in_order(self):
        text = block("a.png", b"one") + "\n2026-12-19T13:06:22Z other line\n" + block("b.png", b"two")
        self.assertEqual(sim.extract(text), [("a.png", b"one"), ("b.png", b"two")])

    def test_ignores_the_echo_line_of_the_script_itself(self):
        echo = '2026-12-19T13:01:10Z \x1b[36;1m  echo "SIMCHECK-IMG-BEGIN ${name}"\x1b[0m'
        self.assertEqual(sim.extract(echo + "\n" + block("a.png", b"x")), [("a.png", b"x")])

    def test_crlf_line_endings(self):
        text = block("a.png", b"crlf").replace("\n", "\r\n")
        self.assertEqual(sim.extract(text), [("a.png", b"crlf")])

    def test_no_images_gives_empty_list(self):
        self.assertEqual(sim.extract("2026-12-19T13:01:10Z hello"), [])

    def test_truncated_log_is_an_error(self):
        cut = "\n".join(block("a.png", b"abcdef").splitlines()[:-1])
        with self.assertRaises(sim.LogError):
            sim.extract(cut)

    def test_begin_without_end_before_next_begin_is_an_error(self):
        first = "\n".join(block("a.png", b"abcdef").splitlines()[:-1])
        with self.assertRaises(sim.LogError):
            sim.extract(first + "\n" + block("b.png", b"x"))

    def test_broken_base64_is_an_error(self):
        s = "2026-12-19T13:06:21Z "
        text = f"{s}SIMCHECK-IMG-BEGIN a.png\n{s}!!!!\n{s}SIMCHECK-IMG-END"
        with self.assertRaises(sim.LogError):
            sim.extract(text)


if __name__ == "__main__":
    unittest.main()
