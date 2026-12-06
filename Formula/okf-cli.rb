# Template of the tap formula rierek/homebrew-tap Formula/okf-cli.rb. scripts/render-formula.sh fills it;
# the release workflow pushes the result at each rel-* tag, scripts/brew-local-check.sh checks it locally.
# It installs the prebuilt release binary of the platform and the agent skill; nothing is built.
class OkfCli < Formula
  desc "CLI and MCP server for Open Knowledge Format (OKF) catalogues"
  homepage "https://github.com/rierek/okf-cli"
  version "0.3.0"
  license "Apache-2.0"

  on_macos do
    on_arm do
      url "https://github.com/rierek/okf-cli/releases/download/rel-0-3-0/okf-darwin-arm64"
      sha256 "6abab9340b2073b1a4510f846e220d68f79a05f4d3652788df61f1daf913b500"
    end
    on_intel do
      url "https://github.com/rierek/okf-cli/releases/download/rel-0-3-0/okf-darwin-amd64"
      sha256 "3364d9816cd8c6567183357e0dbf288aff0521ce80ae851e07cd0a0cc67981b9"
    end
  end
  on_linux do
    on_arm do
      url "https://github.com/rierek/okf-cli/releases/download/rel-0-3-0/okf-linux-arm64"
      sha256 "849a26408b452556b0794a3387e1f11ccbfd39f8d14936f6f57e696041ebe213"
    end
    on_intel do
      url "https://github.com/rierek/okf-cli/releases/download/rel-0-3-0/okf-linux-amd64"
      sha256 "4ba7707a41a286dea7ab15b74abb9a47b131728ffa196a3717a3732619d38b22"
    end
  end

  conflicts_with "okf-memory/tap/okf", because: "both install a binary named okf"

  resource "skill" do
    url "https://github.com/rierek/okf-cli/releases/download/rel-0-3-0/okf-skill.tar.gz"
    sha256 "f731b45f559ac3e23d3169a3e902d5da8f46f815e08904ce9310875afc1eb203"
  end

  def install
    bin.install Dir["okf-*"].first => "okf"
    chmod 0755, bin/"okf"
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
