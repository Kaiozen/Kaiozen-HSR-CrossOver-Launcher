# Contributing

Keep changes small and easy to verify. If the app writes or replaces something, it should check that the result is actually correct before reporting success.

Before opening a pull request on macOS:

```zsh
swift test -c release
./Scripts/BUILD-MAC-APP.command
```

Do not add `jadeite.exe`, HoYoPlay files, Star Rail game files, or other third-party binaries to this repository.
