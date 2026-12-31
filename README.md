# Tasia Kernel

[Read the documentation and explore live updates →](https://tasia-ai.github.io/tasia-kernel/)

**0.1.0 · Bootable x86-64 lab for QEMU**

Tasia Kernel explores whole-system integrity and anti-cheat controls alongside modular updates. The first build boots into long mode, sets write protection and NX page permissions, and runs ten checks on a single emulated CPU. The CPU must fault on a deliberate write to kernel text. A protected score service rejects a raw edit, switches between two built-in handlers and carries 42 points into a new representation before request 43.

### Run the Debian lab

Download the [amd64 package](downloads/tasia-kernel-lab_0.1.0_amd64.deb) and [checksums](downloads/SHA256SUMS) in the same folder. On Debian amd64 with QEMU installed, you can run it without root.

```sh
sha256sum -c SHA256SUMS
dpkg-deb -x tasia-kernel-lab_0.1.0_amd64.deb lab
lab/usr/bin/tasia-kernel-lab lab/usr/share/tasia-kernel-lab/tk.elf
```

Alternatively, install with `sudo apt install ./tasia-kernel-lab_0.1.0_amd64.deb` and run `tasia-kernel-lab`. The package contains only the launcher and guest image. It leaves GRUB and the host kernel alone. The unsigned lab build uses QEMU TCG, no network or disk, serial output and a 15-second timeout. Expect `TK SELFTEST PASS` and exit status 0.

### Build from source

Use x86-64 Linux, [Blood 0.0.28](https://github.com/anomalyco/blood/releases/tag/v0.0.28), GCC, GNU Make, binutils, dpkg and qemu-system-x86. Run `make clean deb`. This runs three Blood VM tests and boots the guest before packaging. The build directory is disposable.

- [Blood](main.blood) implements authorization, migration, counter arithmetic and manager epochs. The build links four integer-only native function bodies from the compiler archive using internal symbol names. This experimental ABI depends on that compiler version. Hosted runtime wrappers are excluded.
- [Assembly](boot.S) sets up paging, long mode and the fault probe. [C](kernel.c) handles serial I/O, dispatch and boot tests. The ELF32 Multiboot container carries a 64-bit payload.
- The memory fault is real inside the VM. Roles and health checks are test inputs. The manager handoff changes a generation number. There are no independent manager processes, signed module loader, concurrent users, game integration or host-wide enforcement. Privileged guest code could change page tables. The score example tests a policy boundary only.
- Future protection should bind permissions to isolated callers and use server-side game validation. The next experiment is concurrent service replacement with a bounded queue and crash recovery.

## Proposed architecture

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
