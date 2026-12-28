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
- **`Vec3`, `Vec4` and `Mat4`**: dot products add in 64 bits and round once. Their parts have to be within 16,384 units,
  and with that bound no sum overflows.
- **`Angle`, `sin`, `cos` and `atan2`**: whole-number angles, 65,536 to a turn. A test compares the sine and cosine of
  every angle with the nearest value that an `Fx` can hold.
- **`slice::add_scaled`**: `pos = pos + vel * dt` over a whole column of numbers, eight at a time in the machine code,
  with the same bits as `Fx::mul` and `Fx::add`.

In the [build VM](https://github.com/rctejon/badger/tree/main/vm):

| Command | What it does |
|---|---|
| `tools/check.sh` | Checks every proof, and that the source has no floats and no way around the proofs |
| `tools/known-tests.sh` | Compares results with published values, and with the same sums done another way in 128 bits |
| `tests/trig/run.sh` | Compares the sine and cosine of all 65,536 angles with the nearest values, and measures `atan2` |
| `tools/negative-control.sh` | Breaks the crate in four ways, and confirms that each one is rejected for the right reason |

The commands in `tools/` take a crate folder as an optional argument. Each command exits with 0 only if all is well.
