class Wick < Formula
  desc "Native Docker-compatible client for Wisp on Apple Silicon"
  homepage "https://github.com/braheezy/wick"
  url "https://github.com/braheezy/wick.git", tag: "v0.1.0", revision: "8eb36af3389edd8127f15b73f1567a68a9786d8d"
  version "0.1.0"

  bottle do
    root_url "https://github.com/braheezy/wick/releases/download/v0.1.0"
    sha256 arm64_sequoia: "b0a1b15428374201bc762756947c8247062b0aef770720945d6f2a19ea4e3acb"
  end

  license "Apache-2.0"
  head "https://github.com/braheezy/wick.git", branch: "main"

  depends_on arch: :arm64
  depends_on :macos

  # Zig fetches the dependencies pinned in build.zig.zon.
  allow_network_access! :build

  resource "zig" do
    url "https://ziglang.org/download/0.17.0/zig-aarch64-macos-0.17.0.tar.xz"
    sha256 "b607e9b9234790a008116ae5bdb71c6243b84b9fb42a53a9e70fde41c06c536a"
  end

  def install
    resource("zig").stage buildpath/"toolchain"
    system buildpath/"toolchain/zig", "build", "install", "wick-client",
           "--prefix", prefix, "-Doptimize=ReleaseSafe"
  end

  def caveats
    <<~EOS
      Set DOCKER_HOST to the Unix socket of a running Wick engine.
      The client does not start a VM.
    EOS
  end

  test do
    %w[NOTICE LICENSE.libxev LICENSE.libyaml].each do |name|
      assert_predicate pkgshare/name, :file?
    end
    assert_match "aarch64-macos", shell_output(bin/"wisp-diagnostic")
    (testpath/"compose.yaml").write <<~YAML
      services:
        web:
          image: alpine
    YAML
    assert_equal "web", shell_output("#{bin}/wick compose -p smoke config --services").strip
  end
end
