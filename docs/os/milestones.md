# Milestones and the archive

**A rolling distribution with a preserved past.**

FenrirOS rolls: an installed system keeps up with the packages through `apk` (updating.md) and is not reinstalled when a new version of the installation media comes out. The version number, like 1.0, names a **milestone**: a set of installation media made from one state of the package repository. A new milestone is published when the media need to catch up with the software, install more reliably, leave less to update after installing, or support newer hardware.

Every milestone is also **archived**. Its installation media, its binary package repository and its build cache are kept together, so that a user can install, maintain, modify and rebuild that release later without depending on any server that may by then be gone.

This page describes what a milestone is meant to contain. No milestone has been published yet: FenrirOS is in pre-release, and there is no public package server (repository-iso.md).

## What a milestone holds

For milestone 1.0 the files are named like this:

| Artifact | Purpose |
|---|---|
| `FenrirOS-1.0-x86_64.iso` | the standard installation medium |
| `FenrirOS-1.0-devel-x86_64.iso` | the development and build environment |
| `FenrirOS-1.0-repo-x86_64.iso` | a complete snapshot of the binary package repository (repository-iso.md) |
| `FenrirOS-1.0-cache.iso` | the cached sources and other build inputs, for rebuilding offline |

## What the archive is for

With these four, someone can years later:

- install FenrirOS 1.0;
- add software from its original repository;
- rebuild single packages with dkbuild (dkbuild.md);
- change historical software and build it again;
- rebuild the whole distribution offline;
- recreate an old development environment without the upstream sites the sources came from.

Builds in dkbuild already run offline (the network is used only to fetch sources), which is what makes the build cache possible.

## Three ways to use it

| Model | Behaviour |
|---|---|
| Stable | continuously rolling, tested packages |
| Unstable | continuously rolling, development packages |
| Archived | frozen milestone packages and build inputs |

An archived milestone suits historical research, keeping old industrial software running, teaching, regression tests and machines that are never online. It keeps the security fixes of its day and none that came later, so think about where such a machine is connected to a network.
