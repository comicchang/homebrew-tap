class Herdr < Formula
  desc "Terminal workspace manager for AI coding agents (comicchang fork with native prefix+D detach_others)"
  homepage "https://github.com/comicchang/herdr"
  version "0.9.5.1"
  license "Apache-2.0"

  on_macos do
    on_arm do
      url "https://github.com/comicchang/herdr/releases/download/v0.9.5.1/herdr-macos-aarch64.tar.gz"
      sha256 "71f0812dc78e85eba161be19f0fdac6e137b0a9bd9ae87f485ba7232a3eda764"
    end

    on_intel do
      url "https://github.com/comicchang/herdr/releases/download/v0.9.5.1/herdr-macos-x86_64.tar.gz"
      sha256 "125dfa65ca5c3d1310274d58c49de55d2ba4dbdaf22eb98e110223273e25b16a"
    end
  end

  on_linux do
    on_intel do
      url "https://github.com/comicchang/herdr/releases/download/v0.9.5.1/herdr-linux-x86_64"
      sha256 "e02ef3fec7a8a70cce4a268e149549a565b787e439dd1d3f0485acc17eb0692d"
    end

    on_arm do
      url "https://github.com/comicchang/herdr/releases/download/v0.9.5.1/herdr-linux-aarch64"
      sha256 "9d2406c1476efe85dafca2398db5783b21b9d062b1c736cbdc75f960d4cbd17c"
    end
  end

  livecheck do
    url "https://github.com/comicchang/herdr/releases/latest"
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
      `herdr server detach-others`, and optional `[server] exclusive_client_geometry`.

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
