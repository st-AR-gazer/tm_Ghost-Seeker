# Record Scrubber

An Openplanet plugin for scrubbing through ghost runs in Trackmania 2020.

The 'Record Scrubber' plugin rewritten from scratch using the ideas behind the existing plugin 'Ghost Scrubber' as a starting point. As the previous DEV is MIA and has not been heard from in years, this plugin is meant as a rough replacement for that one. And as a more lightweight alternative for the more expansive Ghosts++ plugin, which covers other aspects of what this plugin does and more.

## Build

Run `python _build.py -o RecordScrubber` in the repository root to create `RecordScrubber.op`. Packaging does not compile AngelScript.

## Source

- `src/initialization.as` forwards Openplanet callbacks.
- `src/app` owns the window, settings and plugin lifecycle.
- `src/playback` reads session state and validates run timing.
- `src/ui` renders the scrubber.
- `src/toolkit` contains shared logging and utilities.

## Credits

Made by me, ar
Though [Ghosts++ by XertroV](https://github.com/XertroV/tm-ghosts-plus-plus) was used as a reference for
spectator state and some playback stuff.
