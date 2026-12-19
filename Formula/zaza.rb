class Zaza < Formula
  desc "Game Boy Advance emulator for macOS"
  homepage "https://github.com/braheezy/zaza"
  url "https://github.com/braheezy/zaza.git", tag: "0.1.0"
  version "0.1.0"
  head "https://github.com/braheezy/zaza.git", branch: "main"

  depends_on arch: :arm64
  depends_on :macos

  # Zig fetches the dependencies pinned in build.zig.zon.
  allow_network_access! :build

  # Mach 2026.4.10-mach, as nominated in build.zig.zon.
  resource "zig" do
    url "https://pkg.hexops.org/zig/zig-aarch64-macos-0.16.0-dev.3142+5ccfeb926.tar.xz"
    sha256 "0ab967ed551814e7450ce9b6dc11853c96697e9307b8f9bb4283669d3a9860a8"
  end

  def install
    resource("zig").stage buildpath/"toolchain"
    output = buildpath/"output"
    system buildpath/"toolchain/zig", "build", "desktop", *std_zig_args(prefix: output)
    prefix.install output/"Zaza.app", output/"share"
    bin.install_symlink prefix/"Zaza.app/Contents/MacOS/zaza"
  end

  def caveats
    <<~EOS
      Launch the desktop player with zaza or open #{opt_prefix}/Zaza.app.
    EOS
  end

  test do
    player = prefix/"Zaza.app/Contents/MacOS/zaza"
    assert_predicate player, :executable?
    assert_equal player, (bin/"zaza").realpath
    refute_predicate bin/"zaza-cli", :exist?
    system "/usr/bin/plutil", "-lint", prefix/"Zaza.app/Contents/Info.plist"
  end
end
