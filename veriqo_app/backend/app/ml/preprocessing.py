import html
import re
from typing import FrozenSet

# Keep negation words out of stopword removal so bigrams like
# "not good", "no cast", "never greasy" retain polarity signal.
NEGATION_WORDS: FrozenSet[str] = frozenset(
    {
        "no",
        "not",
        "never",
        "neither",
        "nor",
        "none",
        "nothing",
        "nowhere",
        "hardly",
        "barely",
        "scarcely",
        "without",
        "cannot",
        "cant",
        "wont",
        "dont",
        "doesnt",
        "didnt",
        "isnt",
        "arent",
        "wasnt",
        "werent",
        "wouldnt",
        "couldnt",
        "shouldnt",
    }
)

BASIC_ENGLISH_STOPWORDS: FrozenSet[str] = frozenset(
    {
        "a",
        "an",
        "the",
        "and",
        "or",
        "of",
        "to",
        "in",
        "on",
        "at",
        "for",
        "with",
        "by",
        "from",
        "is",
        "are",
        "was",
        "were",
        "be",
        "been",
        "being",
        "this",
        "that",
        "these",
        "those",
        "it",
        "its",
        "i",
        "my",
        "me",
        "we",
        "our",
        "you",
        "your",
        "they",
        "their",
        "he",
        "she",
        "as",
        "so",
        "if",
        "into",
        "about",
        "also",
        "very",
    }
) - NEGATION_WORDS

_HTML_TAG_RE = re.compile(r"<[^>]+>")
_URL_RE = re.compile(r"(https?://\S+|www\.\S+)", re.IGNORECASE)
_CONTRACTIONS = {
    r"\bcan't\b": "cannot",
    r"\bwon't\b": "will not",
    r"\bdon't\b": "do not",
    r"\bdoesn't\b": "does not",
    r"\bdidn't\b": "did not",
    r"\bisn't\b": "is not",
    r"\baren't\b": "are not",
    r"\bwasn't\b": "was not",
    r"\bweren't\b": "were not",
    r"\bwouldn't\b": "would not",
    r"\bcouldn't\b": "could not",
    r"\bshouldn't\b": "should not",
    r"\bn't\b": " not",
}
_NON_ALNUM_RE = re.compile(r"[^a-z0-9\s%+]")
_WHITESPACE_RE = re.compile(r"\s+")


def clean_review_text(text: str | None, remove_stopwords: bool = False) -> str:
    """Normalize review text for TF-IDF while preserving negation words.

    Steps:
    1. Handle None / non-string safely.
    2. Unescape HTML entities and strip HTML tags.
    3. Strip URLs.
    4. Lowercase and expand negation contractions (e.g., "doesn't" -> "does not").
    5. Remove punctuation noise while keeping alphanumeric, % and +.
    6. Normalize whitespace.
    """
    if not text or not isinstance(text, str):
        return ""

    cleaned = html.unescape(text)
    cleaned = _HTML_TAG_RE.sub(" ", cleaned)
    cleaned = _URL_RE.sub(" ", cleaned)
    cleaned = cleaned.lower()

    for pattern, replacement in _CONTRACTIONS.items():
        cleaned = re.sub(pattern, replacement, cleaned)

    cleaned = _NON_ALNUM_RE.sub(" ", cleaned)
    cleaned = _WHITESPACE_RE.sub(" ", cleaned).strip()

    if remove_stopwords and cleaned:
        tokens = [t for t in cleaned.split(" ") if t not in BASIC_ENGLISH_STOPWORDS]
        cleaned = " ".join(tokens)

    return cleaned
