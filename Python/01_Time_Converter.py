# 01_Time_Converter.py
def minutes_to_human(minutes: int) -> str:
    if minutes < 0:
        raise ValueError("Minutes must be non-negative")
    hrs = minutes // 60
    mins = minutes % 60
    parts = []
    if hrs == 1:
        parts.append(f"{hrs} hr")
    elif hrs > 1:
        parts.append(f"{hrs} hrs")
    if mins == 1:
        parts.append(f"{mins} minute")
    elif mins > 1 or mins == 0:
        parts.append(f"{mins} minutes")
    return ' '.join(parts)

if __name__ == '__main__':
    tests = [130, 110, 0, 61, 1]
    for t in tests:
        print(f"{t} -> {minutes_to_human(t)}")
