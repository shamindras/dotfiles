"""Smart title case for bib titles.

Titles render in title case: every word capitalized except small function
words (articles, coordinating conjunctions, short prepositions), which stay
lowercase unless they open the title, follow a colon, or close the title.
Protected tokens (names, acronyms, Roman numerals, mixed-case words) keep
their canonical form and are brace-wrapped so no BibTeX style can downcase
them: {Fourier} Analysis and {Hausdorff} Dimension. Ordinary capitalized
words are left unbraced on purpose — a sentence-casing style may lower them
harmlessly, while the braced names survive every style.

Data file (one token per line): data/protected-words.txt — canonical forms
(Fourier, SQL, II, McGraw, LaTeX).
"""

import os
import re

_DATA = os.path.join(os.path.dirname(__file__), "data")


def _load(name):
    with open(os.path.join(_DATA, name), encoding="utf-8") as fh:
        return [ln.strip() for ln in fh if ln.strip()]


PROTECTED = {w.lower(): w for w in _load("protected-words.txt")}

# John Gruber-style small words: lowercase in title case unless first/last
# in the title or following a colon.
SMALL_WORDS = {
    "a", "an", "and", "as", "at", "but", "by", "en", "for", "if", "in",
    "nor", "of", "on", "or", "per", "the", "to", "v", "vs", "via",
}

_WORD = re.compile(r"[A-Za-zÀ-ÖØ-öø-ÿ\u0100-\u024F]+(?:['’][A-Za-z]+)?")


def _case_token(tok, boundary, brace):
    """Title-case one token; record brace-protected forms in `brace`."""
    m = re.fullmatch(r"(.+?)(['’][Ss]?)?", tok)
    base, poss = m.group(1), (m.group(2) or "")
    low = base.lower()
    poss = poss.lower().replace("’", "’")      # possessive cased down
    if low in PROTECTED:
        out = PROTECTED[low] + poss
        brace.append(out)
        return out
    if any(c.isupper() for c in base[1:]) and not base.isupper():
        brace.append(tok)                      # McGraw, LaTeX — keep verbatim
        return tok
    if low in SMALL_WORDS and not boundary:
        return low + poss
    if base.isupper() and len(base) > 1:       # shouting input: normalize
        return base.capitalize() + poss
    return base[0].upper() + base[1:] + poss


def smart_title_case(text):
    """Cased text plus the set of tokens that must be brace-protected."""
    if not text:
        return text, set()
    matches = list(_WORD.finditer(text))
    if not matches:
        return text, set()
    out, braced = [], []
    pos = 0
    boundary = True                            # title start
    last_start = matches[-1].start()
    for m in matches:
        gap = text[pos:m.start()]
        out.append(gap)
        if pos and re.search(r"[:?!]", gap):
            boundary = True
        tok = m.group(0)
        out.append(_case_token(tok, boundary or m.start() == last_start, braced))
        boundary = False
        pos = m.end()
    out.append(text[pos:])
    return "".join(out), set(braced)


def brace_protected(cased, braced):
    """Wrap every protected token occurrence in braces for BibTeX."""
    if not braced:
        return cased
    pattern = re.compile(
        r"(?<![A-Za-z{])("
        + "|".join(re.escape(w) for w in sorted(braced, key=len, reverse=True))
        + r")(?![A-Za-z}])"
    )
    return pattern.sub(r"{\1}", cased)


def bib_title(text):
    """One-call helper: smart title case, then brace protection."""
    cased, braced = smart_title_case(text)
    return brace_protected(cased, braced)
