# The Homebrew formula for the terminal client, rendered by app/publish.sh into
# kopilati/convene-releases as Formula/convene-cli.rb — in the tap the cask is in:
# `brew tap kopilati/releases https://github.com/kopilati/convene-releases`.
# The version, the three checksums and the repository the archives are released in are filled in.
class ConveneCli < Formula
  desc "Convene in a terminal, and convene serve for editors such as Neovim"
  homepage "https://github.com/kopilati/convene-releases"
  version "0.9.23"
  license "MIT"

  on_macos do
    on_arm do
      url "https://github.com/kopilati/convene-releases/releases/download/v#{version}/convene-cli-#{version}-macos-arm64.tar.gz"
      sha256 "cafecf6e7cbb7a454899c5db144ede854c87d425cebd4f0b99508afa9fe73ac7"
    end
    on_intel do
      url "https://github.com/kopilati/convene-releases/releases/download/v#{version}/convene-cli-#{version}-macos-x86_64.tar.gz"
      sha256 "7551cd2e57d4abfc370776320bca4cb8400d7eb0b95b538b7c3e02e9e6ee1793"
    end
  end

  on_linux do
    on_intel do
      url "https://github.com/kopilati/convene-releases/releases/download/v#{version}/convene-cli-#{version}-linux-x86_64.tar.gz"
      sha256 "93c96cc1426d437b20cf3c8a3612f62d5220a48b0ff2768f2565f1c5e8087be0"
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
