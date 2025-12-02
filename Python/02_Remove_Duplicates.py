# 02_Remove_Duplicates.py
def remove_duplicates(s: str) -> str:
    result = []
    seen = set()
    for ch in s:
        if ch not in seen:
            result.append(ch)
            seen.add(ch)
    return ''.join(result)

if __name__ == '__main__':
    examples = [
        "banana",
        "abcaabc",
        "",
        "a",
        "AAaaBB"
    ]
    for ex in examples:
        print(f"{ex} -> {remove_duplicates(ex)}")
