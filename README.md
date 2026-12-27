# badger-math

Fixed-point numbers, vectors, matrices, deterministic trig, and seeded RNG for Badger Engine (pure Rattle)

## Role in Badger Engine

This is the math foundation: fixed-point numbers, vectors, matrices, deterministic trigonometry and a seeded random number generator, so every machine computes the same results. Pure Rattle.

Part of [Badger Engine](https://github.com/rctejon/badger), a pure-Rattle 3D game engine.

## Status

Early stage. The crate has one function so far: `add_sat`, a Q16.16 addition that clamps at the ends of the range,
with a proof that Rattle checks. In the [build VM](https://github.com/rctejon/badger/tree/main/vm),
`tools/check.sh` checks the proof and `tools/negative-control.sh` confirms that a broken version is rejected.
