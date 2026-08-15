import re
import unicodedata


def normalize_arabic(text: str) -> str:
    """Normalize Arabic text for fuzzy matching (not for display).

    Transformations applied (in order):
    - Strip diacritics / tashkeel (harakat)
    - Unify alef variants (أ إ آ) → ا
    - ى → ي,  ة → ه,  ؤ → و,  ئ → ي
    - Remove tatweel (ـ)
    - Strip leading definite article (ال) from each token
    - Collapse whitespace and lowercase Latin characters

    The goal is maximum recall: two strings that refer to the same place but
    differ only in spelling conventions or dialect should score close to 100.
    """
    # Remove diacritics (tashkeel)
    text = "".join(c for c in unicodedata.normalize("NFD", text)
                   if unicodedata.category(c) != "Mn")
    # Normalize alef variants → ا
    text = re.sub(r"[أإآ]", "ا", text)
    # ى → ي
    text = text.replace("ى", "ي")
    # ة → ه  (ta marbuta — often dropped in Palestinian dialect)
    text = text.replace("ة", "ه")
    # ؤ → و, ئ → ي
    text = text.replace("ؤ", "و")
    text = text.replace("ئ", "ي")
    # Remove tatweel
    text = text.replace("ـ", "")
    # Strip leading definite article for better token matching
    text = re.sub(r"\bال", "", text)
    # Normalize whitespace
    text = re.sub(r"\s+", " ", text).strip()
    # Lowercase Latin
    text = text.lower()
    return text
