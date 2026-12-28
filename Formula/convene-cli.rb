# The Homebrew formula for the terminal client, rendered by app/publish.sh into
# kopilati/convene-releases as Formula/convene-cli.rb — in the tap the cask is in:
# `brew tap kopilati/releases https://github.com/kopilati/convene-releases`.
# The version, the three checksums and the repository the archives are released in are filled in.
class ConveneCli < Formula
  desc "Convene in a terminal, and convene serve for editors such as Neovim"
  homepage "https://github.com/kopilati/convene-releases"
  version "0.9.21"
  license "MIT"

  on_macos do
    on_arm do
      url "https://github.com/kopilati/convene-releases/releases/download/v#{version}/convene-cli-#{version}-macos-arm64.tar.gz"
      sha256 "007cce58d230f46ee5fc2695b600625c54c60fe35621227b6b3b9d2426b602f0"
    end
    on_intel do
      url "https://github.com/kopilati/convene-releases/releases/download/v#{version}/convene-cli-#{version}-macos-x86_64.tar.gz"
      sha256 "fe594a4e037e72df603ebacd84c813d125e0cd42bcb2c8f4c94653752be6793e"
    end
  end

  on_linux do
    on_intel do
      url "https://github.com/kopilati/convene-releases/releases/download/v#{version}/convene-cli-#{version}-linux-x86_64.tar.gz"
      sha256 "d77f32a568d87c88be38a616eae0059d723ba6fc743400db1052bd1e424da744"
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
