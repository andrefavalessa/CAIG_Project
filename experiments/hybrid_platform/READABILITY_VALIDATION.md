# MATLAB readability review

Verified on 2026-11-29 with MATLAB R2025a Update 1.

## Changes

All 39 MATLAB functions in this experiment now include Portuguese guided
comments describing their inputs, outputs, scientific role and interpretation
boundaries. Additional comments identify stages of common-motion generation,
sampling, Zhang calibration, Wang ambiguity resolution, bias correction and
known-attitude navigation. Function bodies, control blocks, switch cases and
continued expressions are indented consistently. Existing scientific attribution
and limitations remain in the source.

This experiment had not previously been tracked in the upstream repository.
Its first publication includes the existing self-contained source and provenance
documents, plus the root convenience entrypoint. Generated runs, ZIP archives,
standalone Wang sources and unrelated local edits are excluded.

## Preservation and verification

- For every MATLAB file, the sequence of nonempty, non-comment lines is exactly
  equal to the pre-review version after removing leading whitespace. No internal
  expression spacing, literals, equations, parameters or execution order changed.
- `test_hybrid_platform` passed, including its local accelerometer suite.
- MATLAB Code Analyzer reported no issues in all 39 experiment MATLAB files.
- A full 600 s simulation and `hybrid_validate` passed. All ten scientific and
  configuration groups were exactly equal (`isequaln`) to the saved validated
  reference: `cfg`, `motion`, `gyro`, `mapping`, `quantumIndex`,
  `estimatorSettings`, `accelerometer`, `linear`, `navigation`, `validation`.
- The test runner preserved the caller's path and global RNG state.
- SHA-256 inventory checks confirmed that both original experiment trees were
  unchanged by this review, including pre-existing local edits.

The reference is the existing run
`outputs/runs/tp5684ed63_3fa1_4c39_8c1f_50f862a0b365/hybrid_results.mat`.
Generated reference data are not included in Git. Audit scripts, backups and
reports for this review were kept outside the repository under
`D:/carto/intercambio/output/hybrid_readability/`.

## Repeat the local unit suite

From the experiment directory in MATLAB:

```matlab
report = test_hybrid_platform;
```

To generate a new complete simulation and its own figures/results:

```matlab
result = run_hybrid_platform;
```

These checks preserve the existing scope: separate angular/linear estimators,
idealized CAIG probabilities, three scalar Wang channels and known simulated
attitude for navigation. They do not establish autonomous INS performance.
