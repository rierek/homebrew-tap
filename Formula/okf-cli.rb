# Template of the tap formula rierek/homebrew-tap Formula/okf-cli.rb. scripts/render-formula.sh fills it;
# the release workflow pushes the result at each rel-* tag, scripts/brew-local-check.sh checks it locally.
# It installs the prebuilt release binary of the platform and the agent skill; nothing is built.
class OkfCli < Formula
  desc "CLI and MCP server for Open Knowledge Format (OKF) catalogues"
  homepage "https://github.com/rierek/okf-cli"
  version "0.3.1"
  license "Apache-2.0"

  on_macos do
    on_arm do
      url "https://github.com/rierek/okf-cli/releases/download/rel-0-3-1/okf-darwin-arm64"
      sha256 "7c77fd21241332e7182016a1439d44b3ab23195052cfd48eff1a48e1f38be2d4"
    end
    on_intel do
      url "https://github.com/rierek/okf-cli/releases/download/rel-0-3-1/okf-darwin-amd64"
      sha256 "2def7591b8dfdd97dfe4b7809e6811e3ae1fb2c54e95ad7b7952c8cd1211a28c"
    end
  end
  on_linux do
    on_arm do
      url "https://github.com/rierek/okf-cli/releases/download/rel-0-3-1/okf-linux-arm64"
      sha256 "0998fe7be1f6bb46548bad4f97837d1a40617f26e7a16236268fb20cc42637b5"
    end
    on_intel do
      url "https://github.com/rierek/okf-cli/releases/download/rel-0-3-1/okf-linux-amd64"
      sha256 "80733fe8c6a6038616ad67832d67a45523fb4d359f7866debe1fe585f2d04af5"
    end
  end

  conflicts_with "okf-memory/tap/okf", because: "both install a binary named okf"

  resource "skill" do
    url "https://github.com/rierek/okf-cli/releases/download/rel-0-3-1/okf-skill.tar.gz"
    sha256 "8595159cea5c6a6558f779671de32529e5189d3fbe699e3f85ecdafc98a9d580"
  end

  def install
    bin.install Dir["okf-*"].first => "okf"
    chmod 0755, bin/"okf"
    bin.install_symlink bin/"okf" => "okf-cli"
    # `okf install` finds its package root as the nearest ancestor of the binary that holds
    # skills/okf/SKILL.md; here that is the keg prefix, next to bin/okf.
    resource("skill").stage { (prefix/"skills/okf").install Dir["*"] }
  end

  def caveats
    <<~EOS
      Wire okf into your coding agents and shells (previews first, changes nothing):
        okf install
      Then perform it:
        okf install --apply
    EOS
  end

  test do
    assert_match "usage:", shell_output("#{bin}/okf --help")
    assert_match "okf-cli", shell_output("#{bin}/okf-cli --version")
    # the package root of the binary is the keg: skills/okf sits next to bin/
    assert_path_exists prefix/"skills/okf/SKILL.md"
    # a stub `claude` makes the plan name the MCP command: the keg's own binary, with `mcp`
    (testpath/"stub").mkpath
    (testpath/"stub/claude").write "#!/bin/sh\nexit 0\n"
    chmod 0755, testpath/"stub/claude"
    plan = with_env(PATH: "#{testpath}/stub:#{ENV.fetch("PATH")}") do
      shell_output("#{bin}/okf install --json --only claude")
    end
    assert_match "\"source\": \"#{opt_prefix}\"", plan
    assert_match "okf -- #{opt_bin}/okf mcp", plan
  end
end
