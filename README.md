# Homebrew Tap

Build [Agent](https://github.com/viasnake/agent) on macOS 15 or later with
Homebrew and the Xcode Command Line Tools. The formula builds the CLI and
`Agent.app` for the current architecture. It downloads a temporary Rust
toolchain and signs the local build ad hoc. It does not install Rust globally,
change Gatekeeper settings or provide Apple notarization.

## Install and launch

```sh
brew install --formula viasnake/tap/agent
open "$(brew --prefix viasnake/tap/agent)/Agent.app"
```

Run `agent --help` for CLI commands and `agent status` to check the VM.
For first-time VM setup see the [Agent instructions](https://github.com/viasnake/agent#初回セットアップ).

To add a Finder shortcut, run once. This link follows upgrades.

```sh
mkdir -p ~/Applications
ln -s "$(brew --prefix viasnake/tap/agent)/Agent.app" ~/Applications/
```

## Upgrade or migrate from the ZIP

1. In the old app, disable login startup if enabled. The login item records the
   exact executable path. Stop the VM, back it up, and quit the app.
2. When migrating from the ZIP, use the install command above. Otherwise run
   `brew update` and `brew upgrade viasnake/tap/agent`.
3. Open the Homebrew app. For an existing VM, choose **仮想マシン → 通常の更新**
   to update the guest. Homebrew updates the host binaries only.
4. Re-enable login startup if needed.

To uninstall, turn off login startup, stop the VM, quit the app, remove the
optional Finder shortcut and run `brew uninstall viasnake/tap/agent`. This
leaves VM data and backups in place.

## Release updates

The [Agent workflow](https://github.com/viasnake/homebrew-tap/actions/workflows/agent.yml)
checks the latest published stable GitHub release at minutes 17 and 47 of
each hour. Scheduled runs may be delayed. A maintainer can also select
**Run workflow** on the default branch. No personal token is required.

The workflow checks the tag and commit, builds and tests the candidate on
Apple Silicon and Intel, then rechecks the release before updating the two
pins in `Formula/agent.rb`. A failed build, downgrade or moved tag blocks
publication. Re-run after fixing a failed check. If GitHub disables the
schedule after 60 days of repository inactivity, re-enable it in Actions.

Run `python3 -m unittest discover -s tests -v` for offline updater tests.
With GitHub CLI authenticated, `python3 scripts/update.py` previews the
latest release without changing the formula.
