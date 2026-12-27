# The Homebrew formula for the terminal client, rendered by app/publish.sh into
# kopilati/convene-releases as Formula/convene-cli.rb — in the tap the cask is in:
# `brew tap kopilati/releases https://github.com/kopilati/convene-releases`.
# The version, the three checksums and the repository the archives are released in are filled in.
class ConveneCli < Formula
  desc "Convene in a terminal, and convene serve for editors such as Neovim"
  homepage "https://github.com/kopilati/convene-releases"
  version "0.9.20"
  license "MIT"

  on_macos do
    on_arm do
      url "https://github.com/kopilati/convene-releases/releases/download/v#{version}/convene-cli-#{version}-macos-arm64.tar.gz"
      sha256 "e23581386262b0af657bb75f4c23adb443cee82acf6a9245dc905cab9bd84ecc"
    end
    on_intel do
      url "https://github.com/kopilati/convene-releases/releases/download/v#{version}/convene-cli-#{version}-macos-x86_64.tar.gz"
      sha256 "3fb852948c32bff6a693e178a9389130d7c136b692240e45f2f27cd8eab484ca"
    end
  end

  on_linux do
    on_intel do
      url "https://github.com/kopilati/convene-releases/releases/download/v#{version}/convene-cli-#{version}-linux-x86_64.tar.gz"
      sha256 "b55fe100b1df1beae2eb96f071214da888e3fc64a8aa351dc20588832e934f40"
    end
  end

  def install
    bin.install "convene-cli"
  end

  def caveats
    <<~EOS
      convene-cli chat --home DIR --name NAME   a person's chats, in this terminal
      convene-cli serve --home DIR              the same, for an editor; the Neovim plugin is
                                                the nvim/ directory of kopilati/convene-releases
    EOS
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/convene-cli --version")
  end
end
