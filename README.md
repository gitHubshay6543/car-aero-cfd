# car-aero-cfd

Steady RANS drag simulations of car-shaped bodies with OpenFOAM, run on GitHub Actions.

- `batches/<name>/shard-NN.tgz`: ready-to-run OpenFOAM cases (simpleFoam, k-omega SST,
  snappyHexMesh, moving ground). Each case folder holds the body surface
  (`constant/triSurface/body.stl`), the dictionaries and an `Allrun` script.
- `run_cases.sh`: runs every unfinished case in a folder, natively or in the official
  `opencfd/openfoam-default` Docker image.
- `results/<name>.tgz`: for each case, the force-coefficient history and the mesh and solver logs.
- **Run batch** workflow (Actions tab): simulates a batch, one machine per shard, and commits its results.

To run a case yourself: unpack a shard, then `sh run_cases.sh <folder>`.

Copyright © Shayaan Syed. All rights reserved. No licence is granted to copy or reuse the
cases or results.
