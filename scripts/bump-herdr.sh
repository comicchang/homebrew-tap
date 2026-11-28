#!/usr/bin/env bash
set -euo pipefail

for bin in gh ruby awk mktemp; do
  if ! command -v "$bin" >/dev/null 2>&1; then
    echo "error: required tool not found in PATH: $bin" >&2
    exit 1
  fi
done

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
UPSTREAM_REPO="comicchang/herdr"

TAG="${1:-}"
if [[ -z "$TAG" ]]; then
  TAG="$(gh release view --repo "$UPSTREAM_REPO" --json tagName --jq '.tagName')"
fi
if [[ ! "$TAG" =~ ^v[0-9]+\.[0-9]+\.[0-9]+([.-][0-9A-Za-z]+)*$ ]]; then
  echo "error: invalid release tag format: $TAG" >&2
  exit 1
fi
VERSION="${TAG#v}"

SUMS="$(gh release download "$TAG" --repo "$UPSTREAM_REPO" -p SHA256SUMS.txt -O -)"

extract_sha() {
  local target="$1"
  local matches
  matches="$(awk -v tgt="$target" '{
    f = $2
    sub(/^(\*|\.\/)/, "", f)
    if (f == tgt) print tolower($1)
  }' <<<"$SUMS")"
  local count
  count="$(printf '%s\n' "$matches" | awk 'NF{c++} END{print c+0}')"
  if [[ "$count" -ne 1 ]]; then
    echo "error: expected exactly 1 checksum for ${target} in ${TAG}, found ${count}" >&2
    exit 1
  fi
  if [[ ! "$matches" =~ ^[0-9a-f]{64}$ ]]; then
    echo "error: invalid sha256 for ${target}: ${matches}" >&2
    exit 1
  fi
  printf '%s' "$matches"
}

SHA_MAC_ARM64="$(extract_sha "herdr-macos-aarch64.tar.gz")"
SHA_MAC_X86_64="$(extract_sha "herdr-macos-x86_64.tar.gz")"
SHA_LIN_X86_64="$(extract_sha "herdr-linux-x86_64")"
SHA_LIN_ARM64="$(extract_sha "herdr-linux-aarch64")"

mkdir -p "$REPO_DIR/Formula"
TMP_FORMULA="$(mktemp "$REPO_DIR/Formula/.herdr.rb.XXXXXX")"
trap 'rm -f -- "$TMP_FORMULA"' EXIT

cat > "$TMP_FORMULA" <<EOF
class Herdr < Formula
  desc "Terminal workspace manager for AI coding agents (comicchang fork with native prefix+D detach_others)"
  homepage "https://github.com/${UPSTREAM_REPO}"
  version "${VERSION}"
  license "Apache-2.0"

  on_macos do
    on_arm do
      url "https://github.com/${UPSTREAM_REPO}/releases/download/${TAG}/herdr-macos-aarch64.tar.gz"
      sha256 "${SHA_MAC_ARM64}"
    end

    on_intel do
      url "https://github.com/${UPSTREAM_REPO}/releases/download/${TAG}/herdr-macos-x86_64.tar.gz"
      sha256 "${SHA_MAC_X86_64}"
    end
  end

  on_linux do
    on_intel do
      url "https://github.com/${UPSTREAM_REPO}/releases/download/${TAG}/herdr-linux-x86_64"
      sha256 "${SHA_LIN_X86_64}"
    end

    on_arm do
      url "https://github.com/${UPSTREAM_REPO}/releases/download/${TAG}/herdr-linux-aarch64"
      sha256 "${SHA_LIN_ARM64}"
    end
  end

  livecheck do
    url :homepage
    strategy :github_latest
  end

  def install
    if OS.mac?
      bin.install "herdr"
    elsif Hardware::CPU.intel?
      bin.install "herdr-linux-x86_64" => "herdr"
    else
      bin.install "herdr-linux-aarch64" => "herdr"
    end
    generate_completions_from_executable(bin/"herdr", "completion")
  end

  def caveats
    <<~EOS
      This is the comicchang/herdr custom fork featuring native prefix+D (detach_others),
      \`herdr server detach-others\`, and optional \`[server] exclusive_client_geometry\`.

      If upstream homebrew/core/herdr is also installed, run:
        brew unlink herdr && brew link --overwrite comicchang/tap/herdr
    EOS
  end

  test do
    assert_match "herdr", shell_output("#{bin}/herdr --version")
    assert_match "detach-others", shell_output("#{bin}/herdr server --help")
    assert_match "detach_others", shell_output("#{bin}/herdr --default-config")
  end
end
EOF

ruby -c "$TMP_FORMULA" >/dev/null
chmod 0644 "$TMP_FORMULA"
mv -f -- "$TMP_FORMULA" "$REPO_DIR/Formula/herdr.rb"
trap - EXIT

echo "Updated $REPO_DIR/Formula/herdr.rb to ${TAG}"
