# Tasia Kernel

[Read the documentation and explore live updates →](https://tasia-ai.github.io/tasia-kernel/)

**Design proposal · Open for technical review**

Can a server replace one kernel service while the rest keep running? Tasia Kernel explores that question with a small supervisor, a replaceable manager and individually versioned modules. Blood is the intended implementation language. This repository currently contains the design only. There is no bootable kernel, live patch or installable Debian package yet.

## What stays running?

```mermaid
flowchart TD
  S[Minimal supervisor] --> A[Active manager]
  S -. validates .-> B[Standby manager]
  A --> R[Service registry]
  R --> N[Network service]
  R --> F[Filesystem service]
  R --> P[Security policy service]
```

The supervisor owns the right to switch managers. Only one manager may change the registry at a time. Modules communicate through versioned interfaces so the manager can change where requests go without changing every caller.

## A first experiment

Start with a counter service in user space. Run a continuous stream of numbered requests and replace the service halfway through. The final count must match the number of unique acknowledged requests. Record the longest pause and repeat with a failed update.

1. Verify the candidate's signature, target, dependencies, interface and state format.
2. Queue new calls within a fixed limit. Drain in-flight calls or abort on timeout.
3. Copy the counter and request history into the candidate. Keep the old instance available.
4. Test the candidate with isolated requests. If it fails, resume the old instance and replay queued calls once.
5. Switch routing atomically and release the queue. Once new writes are acknowledged, recovery requires an up-to-date journal or reverse migration. A stale snapshot could lose data.

## Updating the manager

The standby manager imports a snapshot while the active manager continues serving. Freeze registry changes, synchronize the final changes and validate the standby. The supervisor then transfers exclusive authority by advancing a generation number. Reject operations from older generations. If handoff fails before transfer, keep the current manager active.

An incompatible supervisor change requires a planned restart. Drivers with pending hardware operations, memory management and scheduling each need separate evidence that a live transition is safe.

## Debian deployment plan

| Proposed package | Responsibility |
| --- | --- |
| `tasia-manager` | Coordinate updates and report the active version |
| `tasia-module-*` | Stage versioned service implementations |
| `tasia-kernel-amd64` | Install a future boot image alongside a known-good recovery kernel |

APT would deliver packages. The manager would decide whether each staged update can go live or must wait for reboot. Installing a package alone cannot switch the running kernel. Initial native boot and Linux application compatibility are separate milestones.

## Review questions

- What is the smallest set of operations the supervisor must own?
- How should recovery handle a manager crash immediately after authority transfers?
- Which service should follow the counter test, and what measurable failures would rule out live replacement?

## Technical references

- [Blood compiler and current limitations](https://github.com/anomalyco/blood) — verify freestanding compilation and runtime dependencies before attempting a native boot.
- [Linux livepatch consistency model](https://docs.kernel.org/livepatch/livepatch.html) — background on switching running code.
- [Debian kernel installation](https://www.debian.org/doc/manuals/debian-handbook/sect.kernel-installation.en.html) — boot images and recovery planning.
