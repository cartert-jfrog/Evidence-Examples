"""wordstats: a tiny word-frequency CLI used to demo build + test evidence."""
import re
import sys
from collections import Counter

__version__ = "1.0.0"


def count_words(text):
    """Return a Counter of lowercase words in text."""
    return Counter(re.findall(r"[a-z0-9']+", text.lower()))


def top_words(text, n=5):
    """Return the n most common (word, count) pairs, ties broken alphabetically."""
    return sorted(count_words(text).items(), key=lambda kv: (-kv[1], kv[0]))[:n]


def main(argv=None):
    argv = sys.argv[1:] if argv is None else argv
    text = sys.stdin.read() if not argv else " ".join(argv)
    for word, count in top_words(text):
        print(f"{word}\t{count}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
