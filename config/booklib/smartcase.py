"""Smart sentence case for bib titles.

Titles render as English sentences: lowercase except the first word, the
word after a colon, and protected tokens (names, acronyms, Roman numerals).
Protection is the default: a capitalized token is downcased only when the
corpus-verified common-word list says so, so an unknown name survives even
before it reaches the lexicon. Protected and kept-capital tokens are brace
-wrapped so no BibTeX style can downcase them.

Data files (one token per line):
  data/protected-words.txt  canonical forms (Fourier, SQL, I, V, McGraw)
  data/downcase-words.txt   corpus-verified common words, lowercase
"""

import os
import re

_DATA = os.path.join(os.path.dirname(__file__), "data")


def _load(name):
    with open(os.path.join(_DATA, name), encoding="utf-8") as fh:
        return [ln.strip() for ln in fh if ln.strip()]


PROTECTED = {w.lower(): w for w in _load("protected-words.txt")}
DOWNCASE = set(_load("downcase-words.txt"))

_WORD = re.compile(r"[A-Za-zÀ-ÖØ-öø-ÿ\u0100-\u024F]+")
_POSS = re.compile(r"(['’]s?|['’])$")


def _case_token(tok, sentence_start, brace):
    """Return the cased token; append to `brace` the spans to protect."""
    low = tok.lower()
    if low in PROTECTED:
        out = PROTECTED[low]
        brace.append(out)
        return out
    internal_caps = any(c.isupper() for c in tok[1:])
    if internal_caps:                      # LaTeX, McGraw, OpenGL — keep verbatim
        brace.append(tok)
        return tok
    if tok[0].isupper():
        if low in DOWNCASE:
            out = tok.capitalize() if sentence_start else low
            return out
        # unknown capitalized word: presume proper noun, keep and protect
        brace.append(tok)
        return tok
    # lowercase input stays lowercase; sentence start still capitalizes
    return tok.capitalize() if sentence_start else tok


def smart_sentence_case(text):
    """Cased text plus the set of tokens that must be brace-protected."""
    if not text:
        return text, set()
    out = []
    braced = []
    pos = 0
    sentence_start = True
    for m in _WORD.finditer(text):
        gap = text[pos:m.start()]
        out.append(gap)
        if pos and re.search(r"[:?!]", gap):
            sentence_start = True
        word = m.group(0)
        # possessives attach to the preceding word in the source string
        out.append(_case_token(word, sentence_start, braced))
        sentence_start = False
        pos = m.end()
    out.append(text[pos:])
    return "".join(out), set(braced)


def brace_protected(cased, braced):
    """Wrap every protected token occurrence in braces for BibTeX."""
    if not braced:
        return cased
    pattern = re.compile(
        r"(?<![A-Za-z{])(" + "|".join(re.escape(w) for w in sorted(braced, key=len, reverse=True)) + r")(?![A-Za-z}])"
    )
    return pattern.sub(r"{\1}", cased)


def bib_title(text):
    """One-call helper: smart sentence case, then brace protection."""
    cased, braced = smart_sentence_case(text)
    return brace_protected(cased, braced)
