# Contributing

`tests/install-layout.sh` builds the pinned PipeASIO with the script's own cmake
flags and checks the installed files land where the script says. Needs network.

`tests/check-rules.sh` checks that the script and README still follow this repo's
own rules, like the required build flags and the table of contents. No network.

Neither one tests the game.
