# comicchang/homebrew-tap

Personal Homebrew tap for custom forks and tools.

## Formulae

- `herdr`: Fork of [`herdrdev/herdr`](https://github.com/herdrdev/herdr) from [`comicchang/herdr`](https://github.com/comicchang/herdr) with native `prefix+D` (`detach_others`), `herdr server detach-others` CLI/RPC, and optional `[server] exclusive_client_geometry`.

## Install / Switch from upstream Homebrew `herdr`

```bash
brew tap comicchang/tap

# If upstream homebrew/core/herdr is currently installed:
brew unlink herdr
brew install comicchang/tap/herdr

# Future upgrades:
brew update && brew upgrade comicchang/tap/herdr
```

## Updating Formula after a new `comicchang/herdr` tag

```bash
./scripts/bump-herdr.sh [v0.9.5.x]
```
