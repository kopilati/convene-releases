# The Homebrew cask, rendered by macos/publish.sh (or release.yml) into
# kopilati/convene-releases as Casks/convene.rb — tapped with
# `brew tap kopilati/releases https://github.com/kopilati/convene-releases`.
# The version, the two checksums and the repository the zips are released in are filled in.
cask "convene" do
  # `arch` comes first: the url below interpolates it when the stanza is read, and an arch
  # declared after it rendered "macos-.zip" (F633).
  arch arm: "arm64", intel: "x86_64"

  version "0.9.22"
  sha256 arm: "65a47e891a9381b23b3a812d1e5e6549480327f7aa8e11b5454986a610de0a08", intel: "e5df6ca3bff61676cb71d4a0ad5c464b4d097016b5ce2e2ef74269a7cac7cd99"

  url "https://github.com/kopilati/convene-releases/releases/download/v#{version}/Convene-#{version}-macos-#{arch}.zip"
  name "Convene"
  desc "Private group chat over a mix-net swarm"
  homepage "https://github.com/kopilati/convene"

  app "Convene.app"


  zap trash: "~/Library/Application Support/info.nordhavn.convene"
end
