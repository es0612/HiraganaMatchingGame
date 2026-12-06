"""scripts/check-direct-colors.py のテスト（#74 PR6）。

実行: python3 -I -m unittest discover -s scripts/tests
"""

import importlib.util
import pathlib
import subprocess
import sys
import tempfile
import unittest

_SCRIPT = pathlib.Path(__file__).resolve().parents[1] / "check-direct-colors.py"
_spec = importlib.util.spec_from_file_location("check_direct_colors", _SCRIPT)
check = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(check)

# PR6 の前の画面に実際にあった行。広い式でないと取りこぼす形（三項演算子・return・影）を含む
COUNTED = [
    ".foregroundColor(colorScheme == .dark ? .white : .primary)",
    "LinearGradient(",
    ".fill(Color.orange.opacity(0.2))",
    ".foregroundColor(isUnlocked ? .white : .gray)",
    "case .firstCompletion: return .blue",
    ".shadow(color: .black.opacity(0.1), radius: 3)",
    ".background(RoundedRectangle(cornerRadius: 12).fill(Color.blue.opacity(0.12)))",
    ".foregroundStyle(.secondary)",
    "Color(.systemGray5)",
    ".stroke(Color.secondary, lineWidth: 1)",
]

NOT_COUNTED = [
    ".foregroundStyle(AppPalette.white.color)",
    ".fill(AppPalette.ink.color.opacity(0.1))",
    "let isPrimary = true",
    ".font(.title2)",
    "// .foregroundColor(.red) はコメントなので数えない",
    # 文字の太さの .black は色ではない（最終レビュー）
    ".fontWeight(.black)",
    ".font(.system(size: 10, weight: .black))",
    "Text(title) // .red は行の後ろのコメントなので数えない",
]


class LineTests(unittest.TestCase):
    def test_counts_direct_colors(self):
        for line in COUNTED:
            with self.subTest(line=line):
                self.assertTrue(check.is_direct_color(line))

    def test_ignores_palette_and_other_lines(self):
        for line in NOT_COUNTED:
            with self.subTest(line=line):
                self.assertFalse(check.is_direct_color(line))


class CommandTests(unittest.TestCase):
    def run_script(self, directory, *args):
        return subprocess.run(
            [sys.executable, "-I", str(_SCRIPT), *args, str(directory)],
            capture_output=True, text=True, check=False,
        )

    def test_exit_1_and_count_when_found(self):
        with tempfile.TemporaryDirectory() as tmp:
            pathlib.Path(tmp, "A.swift").write_text("\n".join(COUNTED + NOT_COUNTED) + "\n")
            result = self.run_script(tmp, "--count")
            self.assertEqual(result.returncode, 1)
            self.assertEqual(result.stdout.strip(), str(len(COUNTED)))

    def test_lists_file_and_line(self):
        with tempfile.TemporaryDirectory() as tmp:
            pathlib.Path(tmp, "A.swift").write_text("let a = 1\n.foregroundStyle(.secondary)\n")
            result = self.run_script(tmp)
            self.assertEqual(result.returncode, 1)
            self.assertIn("A.swift:2:", result.stdout)

    def test_exit_2_when_path_missing(self):
        # Views/ を動かしたときに、何も調べずに緑にならない（最終レビュー）
        with tempfile.TemporaryDirectory() as tmp:
            result = self.run_script(pathlib.Path(tmp, "nothing-here"), "--count")
            self.assertEqual(result.returncode, 2)

    def test_exit_2_when_no_swift_files(self):
        with tempfile.TemporaryDirectory() as tmp:
            pathlib.Path(tmp, "README.md").write_text(".red\n")
            result = self.run_script(tmp, "--count")
            self.assertEqual(result.returncode, 2)

    def test_exit_0_when_clean(self):
        with tempfile.TemporaryDirectory() as tmp:
            pathlib.Path(tmp, "A.swift").write_text("\n".join(NOT_COUNTED) + "\n")
            result = self.run_script(tmp, "--count")
            self.assertEqual(result.returncode, 0)
            self.assertEqual(result.stdout.strip(), "0")


if __name__ == "__main__":
    unittest.main()
