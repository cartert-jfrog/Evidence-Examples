import unittest

from wordstats import count_words, top_words


class WordStatsTests(unittest.TestCase):
    def test_counts_case_insensitively(self):
        self.assertEqual(count_words("Go go GO")["go"], 3)

    def test_ignores_punctuation(self):
        self.assertEqual(count_words("hi, there! hi.")["hi"], 2)

    def test_empty_text(self):
        self.assertEqual(top_words(""), [])

    def test_top_words_ordering_and_tiebreak(self):
        self.assertEqual(top_words("b a a c c", 3), [("a", 2), ("c", 2), ("b", 1)])

    def test_top_words_limit(self):
        self.assertEqual(len(top_words("a b c d e f g", 3)), 3)


if __name__ == "__main__":
    unittest.main()
