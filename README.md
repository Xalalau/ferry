# Compact composer: better use of writing space

> English | [简体中文](README.zh-Hans.md)

The narrow composer collapses only when unfocused and blank after trimming whitespace. Background taps and platform dismissal remove actual focus; nonblank drafts retain their writing space. The normal wide layout and pending attachment actions remain available.

## Current correction — 2026-12-15

[Current behavior, Light/Dark screenshots and validation](2026-12-15-focus/README.md).

PR source [708a2936](https://github.com/Xalalau/ferry/commit/708a29369074420c6306f2f20499c7be6b70e739) is integrated into main [cab76663](https://github.com/Xalalau/ferry/commit/cab766637b51f8f609267e81faa8e34fe1cd886d). Android passed 19 composer tests on the PR and 411 tests on main, with zero failures, errors or skips. Web passed nine composer journeys and three browser draft journeys. Native iOS execution remains unavailable in Linux.

## Earlier evidence

- [Original 2026-12-15 space comparison and validation](README.2026-12-15-before-focus.md)
- [Original matched upstream gallery](2026-12-15/README.md)
- [2026-12-12 overview](README.2026-12-12.md)

Earlier captures retain their exact sources and results. The old collapsed-nonblank-draft behavior is superseded by the current correction.
