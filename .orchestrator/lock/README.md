# Locks

One file per shared resource, named after it (for example `test-db`, `build-host`, `client1`). Content: `free` or `holder=<name>; issue=<ref>; since=<ISO time>`. The holder is a short lowercase child name (`orch lock take` refuses session ids). Heavy runs that others can disturb get one too, for example `full-check`.
Only the Orchestrator hands out locks, or a holder hands one over by message with the Orchestrator informed. Every change is logged.
