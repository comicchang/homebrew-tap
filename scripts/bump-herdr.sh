#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
UPSTREAM_REPO="comicchang/herdr"

TAG="${1:-}"
if [[ -z "$TAG" ]]; then
  TAG="$(gh release view --repo "$UPSTREAM_REPO" --json tagName --jq '.tagName')"
fi
VERSION="${TAG#v}"

SUMS="$(gh release download "$TAG" --repo "$UPSTREAM_REPO" -p SHA256SUMS.txt -O -)"
SHA_MAC_ARM64="$(awk '$2=="herdr-macos-aarch64.tar.gz"{print $1}' <<<"$SUMS")"
SHA_MAC_X86_64="$(awk '$2=="herdr-macos-x86_64.tar.gz"{print $1}' <<<"$SUMS")"
SHA_LIN_X86_64="$(awk '$2=="herdr-linux-x86_64"{print $1}' <<<"$SUMS")"
SHA_LIN_ARM64="$(awk '$2=="herdr-linux-aarch64"{print $1}' <<<"$SUMS")"

if [[ -z "$SHA_MAC_ARM64" || -z "$SHA_MAC_X86_64" || -z "$SHA_LIN_X86_64" || -z "$SHA_LIN_ARM64" ]]; then
  echo "error: missing checksums in SHA256SUMS.txt for $TAG" >&2
  exit 1
fi

mkdir -p "$REPO_DIR/Formula"
cat > "$REPO_DIR/Formula/herdr.rb" <<EOF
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
    url "https://github.com/${UPSTREAM_REPO}/releases/latest"
    regex(%r{href=.*?/tag/v?(\d+(?:\.\d+)+)["' >]}i)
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

echo "Updated $REPO_DIR/Formula/herdr.rb to ${TAG}"
