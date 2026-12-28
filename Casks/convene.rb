# The Homebrew cask, rendered by macos/publish.sh (or release.yml) into
# kopilati/convene-releases as Casks/convene.rb — tapped with
# `brew tap kopilati/releases https://github.com/kopilati/convene-releases`.
# The version, the two checksums and the repository the zips are released in are filled in.
cask "convene" do
  # `arch` comes first: the url below interpolates it when the stanza is read, and an arch
  # declared after it rendered "macos-.zip" (F633).
  arch arm: "arm64", intel: "x86_64"

  version "0.9.21"
  sha256 arm: "5c02f066bcfa1fff2ef7c9afeeb07badd2653cd8579380fb7fadbcda197f7ca9", intel: "664069e342cbd95ffbaacd183c9603b0ebbba57ec0c54cf0eb1781b4479047eb"

  url "https://github.com/kopilati/convene-releases/releases/download/v#{version}/Convene-#{version}-macos-#{arch}.zip"
  name "Convene"
  desc "Private group chat over a mix-net swarm"
  homepage "https://github.com/kopilati/convene"

  app "Convene.app"


  zap trash: "~/Library/Application Support/info.nordhavn.convene"
end
