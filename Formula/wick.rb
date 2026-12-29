class Wick < Formula
  desc "Native Docker-compatible client for Wisp on Apple Silicon"
  homepage "https://github.com/braheezy/wick"
  url "https://github.com/braheezy/wick.git", tag: "v0.4.0", revision: "27535f0cb118d8632b856be582a31af276370dc7"
  version "0.4.0"

  bottle do
    root_url "https://github.com/braheezy/wick/releases/download/v0.4.0"
    sha256 arm64_golden_gate: "56ff6c3b7717da98cd9a35b05e8ef0d6caaf147a55aee645ca7ac015d51b9f21"
  end

  license "Apache-2.0"
  head "https://github.com/braheezy/wick.git", branch: "main"

  depends_on arch: :arm64
  depends_on macos: :tahoe
  depends_on "dtc" => :build

  allow_network_access! :build

  resource "zig" do
    url "https://ziglang.org/download/0.17.0/zig-aarch64-macos-0.17.0.tar.xz"
    sha256 "b607e9b9234790a008116ae5bdb71c6243b84b9fb42a53a9e70fde41c06c536a"
  end

  resource "kernels" do
    url "https://github.com/braheezy/wick/releases/download/v0.4.0/wick-kernels-arm64.tar"
    sha256 "588a390438e7890eaa11b9ae11b2be7a26c6ccc13abe983549600f33b16ae660"
  end

  def install
    pkgshare.install "LICENSE"
    resource("zig").stage buildpath/"toolchain"
    resource("kernels").stage buildpath/"kernels"
    system buildpath/"toolchain/zig", "build", "wick-runtime", "--prefix", prefix,
           "-Doptimize=ReleaseSafe", "-Dmanaged=true", "-Dwick-version=#{version}",
           "-Dkernel-dir=#{buildpath}/kernels"
  end

  test do
    assert_equal %w[wick-builder wick-engine], libexec.children.map { |path| path.basename.to_s }.sort
    %w[LICENSE NOTICE LICENSE.libslirp LICENSE.libxev LICENSE.zig-yaml Image builder.Image].each do |name|
      assert_predicate pkgshare/name, :file?
    end
    %w[wick-engine wick-builder].each do |name|
      system "/usr/bin/codesign", "--verify", "--strict", libexec/name
      assert_match "com.apple.security.hypervisor", shell_output("/usr/bin/codesign -d --entitlements - --xml #{libexec/name}")
    end
    [bin/"wick", libexec/"wick-engine", libexec/"wick-builder"].each do |exe|
      shell_output("/usr/bin/otool -L #{exe}").lines.drop(1).each do |line|
        assert_match %r{^\s*/(?:usr/lib|System/Library)/}, line
      end
    end
    assert_match(/^Engine\s+stopped$/, shell_output("#{bin}/wick engine status"))
    (testpath/"compose.yaml").write <<~YAML
      services:
        web:
          image: alpine
    YAML
    assert_equal "web", shell_output("#{bin}/wick compose -p smoke config --services").strip
    refute_predicate testpath/".wick", :exist?
  end
end
