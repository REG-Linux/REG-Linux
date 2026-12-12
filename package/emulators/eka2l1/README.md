# eka2l1

Symbian OS / N-Gage emulator. Upstream: https://github.com/EKA2L1/EKA2L1

Pinned to upstream master. Two patches, both meant for upstream:

- `0001`: `EKA2L1_USE_SYSTEM_FFMPEG=ON` links the system FFmpeg (pkg-config)
  instead of configuring and building the bundled FFmpeg fork. The two things
  the fork adds are on our FFmpeg: the EPOC Record demuxer
  (`board/patches/ffmpeg/0100-*`, backported to 7.1) and the opencore AMR-NB
  encoder (this package selects `BR2_PACKAGE_OPENCORE_AMR`; the FFmpeg package
  then builds with `--enable-version3`, so it becomes LGPL-3.0. rs-ffmpeg,
  linked by REG-Station, is a separate build and is not affected).
- `0002`: builds on Wayland without X11 or desktop OpenGL, with an OpenGL ES
  context (GLES-only boards).

The pinned master has `--jar` (EKA2L1 pull request #973): it installs and runs
a MIDP-1.0 MIDlet through KMidRun on an S60v1 phone.

Requires Qt6, SDL2 and Wayland. Installs to `/usr/eka2l1/`, with
`/usr/bin/eka2l1` for the launcher. The regmsgd generator is `eka2l1.lua`
(systems `ngage` and `symbian`; on `j2me` it is an alternative to the
libretro cores, for MIDP-1.0 games).

N-Gage 2.0 games (`.n-gage`, system `ngage`) need a Symbian 9 phone with the
N-Gage 2.0 application installed (its `.sis`, from the `symbian` system). On
the first launch of a game, the generator copies it to that phone's
`E:\n-gage` and starts the application, which installs it and offers to start
it. Later launches run the installed game directly.
