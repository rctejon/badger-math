# badger-math

Fixed-point numbers, vectors, matrices, deterministic trig, and seeded RNG for Badger Engine (pure Rattle)

## Role in Badger Engine

This is the math foundation: fixed-point numbers, vectors, matrices, deterministic trigonometry and a seeded random number generator, so every machine computes the same results. Pure Rattle.

Part of [Badger Engine](https://github.com/rctejon/badger), a pure-Rattle 3D game engine.

## Status

Early stage. Rattle checks a contract for every function here, with no goal left open:

- **`Fx` and `Wide`**: Q16.16 numbers and 64-bit sums of their products. Results are exact or rounded down, and clamp at
  the ends of the range. Dividing by zero gives `None`.
- **`draw` and `below`**: SplitMix64 random numbers as a pure function of a seed, a stream and a count, and a number
  below a limit.
- **`isqrt`**: the exact square root of a `u64`, rounded down.

Vectors, matrices and angles are being added. In the [build VM](https://github.com/rctejon/badger/tree/main/vm):

| Command | What it does |
|---|---|
| `tools/check.sh` | Checks every proof, and that the source has no floats and no way around the proofs |
| `tools/known-tests.sh` | Compares results with published values, and with the same sums done another way in 128 bits |
| `tools/negative-control.sh` | Breaks the crate in four ways, and confirms that each one is rejected for the right reason |

Each command takes a crate folder as an optional argument, and exits with 0 only if all is well.
