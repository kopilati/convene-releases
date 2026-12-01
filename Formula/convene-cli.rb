# The Homebrew formula for the terminal client, rendered by app/publish.sh into
# kopilati/convene-releases as Formula/convene-cli.rb — in the tap the cask is in:
# `brew tap kopilati/releases https://github.com/kopilati/convene-releases`.
# The version, the three checksums and the repository the archives are released in are filled in.
class ConveneCli < Formula
  desc "Convene in a terminal, and convene serve for editors such as Neovim"
  homepage "https://github.com/kopilati/convene-releases"
  version "0.9.1"
  license "MIT"

  on_macos do
    on_arm do
      url "https://github.com/kopilati/convene-releases/releases/download/v#{version}/convene-cli-#{version}-macos-arm64.tar.gz"
      sha256 "1f973881a5cd9666b5400d1b68f20c3ecce7bde5c22203148206007254bced95"
    end
    on_intel do
      url "https://github.com/kopilati/convene-releases/releases/download/v#{version}/convene-cli-#{version}-macos-x86_64.tar.gz"
      sha256 "03b023c52d7effb4e35b6ebc3e1b8c7694cc4908d1c787c6c1f767ee8a0fb7c0"
    end
  end

  on_linux do
    on_intel do
      url "https://github.com/kopilati/convene-releases/releases/download/v#{version}/convene-cli-#{version}-linux-x86_64.tar.gz"
      sha256 "659822334c0bed4fb892ebb9a0243deea3209e6d8a68df024ce46753f44f46c9"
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
