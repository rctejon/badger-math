"""The exact side of the test, from Python's standard library alone.

    reference.py sines            the nearest sine and cosine of each angle, in steps of 1/65536
    reference.py points           points for atan2, as y and x
    reference.py judge P A        the error of the answers A at the points P

Why the sines are right: a series stops at a term below 10^-45, where each term is less than half of the one before,
so what it leaves out is smaller still. With 60 digits, and no term above 100, all rounding together is below 10^-50.
So a sine is known to 10^-40 steps, and the script fails if one is within 10^-20 of a tie between two values.
"""
import random
import sys
from decimal import Decimal, getcontext

getcontext().prec = 60
TINY = Decimal(10) ** -45
TURN = 65536


def atan_of_inverse(n):
    term = total = 1 / Decimal(n)
    k = 1
    while abs(term) > TINY:
        term /= -n * n
        k += 2
        total += term / k
    return total


PI = 4 * (4 * atan_of_inverse(5) - atan_of_inverse(239))  # Machin's formula


def series(x, term, k):
    total = term
    while abs(term) > TINY or k < 10:
        term *= -x * x / ((k + 1) * (k + 2))
        k += 2
        total += term
    return total


def sin_cos(a):
    x = 2 * PI * a / TURN
    return series(x, x, 1), series(x, Decimal(1), 0)


def nearest(value):
    steps = value * TURN
    result = int(steps.to_integral_value())
    assert abs(abs(steps - result) - Decimal("0.5")) > Decimal(10) ** -20, "too close to a tie"
    return result


def points():
    rng = random.Random(1)
    top = 2**31 - 1
    small = [(y, x) for y in range(-40, 41) for x in range(-40, 41)]
    ends = [-top - 1, -top, -65536, -1, 0, 1, 65536, top]
    edges = [(y, x) for y in ends for x in ends]
    spread = []
    for bits in range(4, 32):
        for _ in range(8000):
            size = 2**bits - 1
            spread.append((rng.randint(-size, size), rng.randint(-size, size)))
    return small + edges + spread


def judge(points_path, answers_path):
    numbers = [int(word) for word in open(points_path).read().split()]
    pairs = list(zip(numbers[::2], numbers[1::2]))
    answers = [int(word) for word in open(answers_path).read().split()]
    assert len(pairs) == len(answers)
    known = {}
    worst, where, farther, total = Decimal(0), None, 0, Decimal(0)
    for (y, x), a in zip(pairs, answers):
        if (y, x) == (0, 0):
            assert a == 0
            continue
        if a not in known:
            known[a] = sin_cos(a)
        s, c = known[a]
        # The tangent of the angle between the point and the answer, which is tiny.
        t = (y * c - x * s) / (x * c + y * s)
        assert x * c + y * s > 0 and abs(t) < Decimal("0.001"), (y, x, a)
        error = abs(t - t**3 / 3 + t**5 / 5) * TURN / (2 * PI)
        total += error
        farther += error > Decimal("0.5")
        if error > worst:
            worst, where = error, (y, x, a)
    print(f"atan2: {len(pairs)} points, worst error {worst:.4f} steps, mean {total / len(pairs):.4f},"
          f" {farther} not the nearest step")
    print("worst at y {:_} x {:_} answer {}".format(*where))
    assert worst < Decimal("0.62")
    print("PASS")


if sys.argv[1] == "sines":
    for angle in range(TURN):
        print(*map(nearest, sin_cos(angle)))
elif sys.argv[1] == "points":
    for point in points():
        print(*point)
else:
    judge(sys.argv[2], sys.argv[3])
