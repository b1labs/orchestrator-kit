# Locks

One file per shared resource, named after it (for example `test-db`, `build-host`, `client1`). Content: `free` or `holder=<id>; issue=<ref>; since=<ISO time>`.
Only the Orchestrator hands out locks, or a holder hands one over by message with the Orchestrator informed. Every change is logged.
