# Contributing

`tests/install-layout.sh` builds the pinned PipeASIO with the script's own cmake
flags and checks the installed files land where the script says. Needs network.

`tests/check-rules.sh` checks that the script and README still follow this repo's
own rules, like the required build flags and the table of contents. No network.

`tests/proton-pick.sh` builds fake Steam folders and checks the script picks the
right Proton and warns when it should. No network.

None of them tests the game.
