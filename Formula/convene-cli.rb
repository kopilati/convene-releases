# The Homebrew formula for the terminal client, rendered by app/publish.sh into
# kopilati/convene-releases as Formula/convene-cli.rb — in the tap the cask is in:
# `brew tap kopilati/releases https://github.com/kopilati/convene-releases`.
# The version, the three checksums and the repository the archives are released in are filled in.
class ConveneCli < Formula
  desc "Convene in a terminal, and convene serve for editors such as Neovim"
  homepage "https://github.com/kopilati/convene-releases"
  version "0.9.15"
  license "MIT"

  on_macos do
    on_arm do
      url "https://github.com/kopilati/convene-releases/releases/download/v#{version}/convene-cli-#{version}-macos-arm64.tar.gz"
      sha256 "d8447b7679f9ad7227b55ce766e0d74d866b1375c1c2a13628b3c792926fbbd6"
    end
    on_intel do
      url "https://github.com/kopilati/convene-releases/releases/download/v#{version}/convene-cli-#{version}-macos-x86_64.tar.gz"
      sha256 "8f04cfb366f7dff30d6ce9c6e5a1c48c7e20cd47d20d7cffebc10599692fcb84"
    end
  end

  on_linux do
    on_intel do
      url "https://github.com/kopilati/convene-releases/releases/download/v#{version}/convene-cli-#{version}-linux-x86_64.tar.gz"
      sha256 "4ba4495d08689427dd1b44f1341b3f06af16617ca7de5aeecdad566306fa8510"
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
