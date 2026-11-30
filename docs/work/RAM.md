# Memory limit

The PC has about 13.5 GB of RAM and is used for other things while Tessera is worked on. Every
Godot run (tests, imports, captures, a game opened for the owner, exports) keeps to these limits:

- **The whole system stays under 12 GB.** Nothing starts above it.
- **At most 3 Godot processes at once**, counting every agent and every session. Several agents
  are run in waves of three at most, one Godot each at a time, and only when the owner asks for
  agents.
- **Each Godot is capped at 1500 MB and gets no swap.** A process that goes past it is killed
  instead of slowing the PC down.
- **Never two Godot on the same working tree at once** (they would import into the same `.godot`).

## How

- Tests: `tests/run.sh <names>` does all of it by itself (slot, cap, no swap, a time limit).
  Never wrap `run.sh` in another slot or lock.
- Any other Godot run, from the repository or from the test project:

  ```
  tests/mem_guard.sh
  tests/godot_slot.sh systemd-run --user --scope -q -p MemoryMax=1500M -p MemorySwapMax=0 -- timeout N godot ...
  ```

  - `tests/mem_guard.sh` waits until the system uses under 10.5 GB (`TESSERA_MEM_START_LIMIT_MB`,
    10752).
  - `tests/godot_slot.sh` takes one of the slots in `~/.cache/tessera_tests/godot.lock*` and starts
    the command only when the memory in use plus 1.5 GB for each busy slot stays under 12 GB
    (`TESSERA_MEM_CEILING_MB`, 12288). Its default is 5 slots; the owner's rule is 3, so
    `TESSERA_GODOT_SLOTS=3` is set when agents run in parallel.
  - `systemd-run ... MemoryMax=1500M MemorySwapMax=0` is the cap; `timeout N` ends a run that hangs.
- A game opened for the owner to play goes the same way, in the background, with a long timeout
  (`timeout 3600`), and is stopped when the owner says "cierra".
- `--import` is a Godot run too, and the heaviest: run it only when pictures or sounds were added.
- Long suites run a small part by default; `tests/run_all.sh` whole only when the owner asks.
