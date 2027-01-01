class Agent < Formula
  desc "Desktop and CLI for a local Pi Durable agent in a Fedora VM"
  homepage "https://github.com/viasnake/agent"
  url "https://github.com/viasnake/agent.git",
      tag:      "v0.5.0",
      revision: "93cab88513e28607a7c89d00a792f5ca718facd0"

  depends_on macos: :sequoia

  # Use the same temporary toolchain on Intel and Apple Silicon. Homebrew
  # no longer ships an Intel macOS bottle for rust. Hashes from rust-lang/rust
  # src/stage0 for the 2026-12-24 stable release.
  resource "rustc" do
    on_arm do
      url "https://static.rust-lang.org/dist/2026-12-24/rustc-1.101.0-aarch64-apple-darwin.tar.xz"
      sha256 "363255fc6383e76914f449499d3262fffa7cedbd1f3141f43a042656372ed1f4"
    end
    on_intel do
      url "https://static.rust-lang.org/dist/2026-12-24/rustc-1.101.0-x86_64-apple-darwin.tar.xz"
      sha256 "d61902508b0d27d80202540b96326879125dbb2c64c87094f095b471d6084f13"
    end
  end

  resource "rust-std" do
    on_arm do
      url "https://static.rust-lang.org/dist/2026-12-24/rust-std-1.101.0-aarch64-apple-darwin.tar.xz"
      sha256 "7122678529507c84881fe191fa2be6d28014b9cbf73723853d161680bffe2b0d"
    end
    on_intel do
      url "https://static.rust-lang.org/dist/2026-12-24/rust-std-1.101.0-x86_64-apple-darwin.tar.xz"
      sha256 "7ba6198488cbb87776cabcb0b711f885a2f3e7fa8ec33b121c48f52c880a01f3"
    end
  end

  resource "cargo" do
    on_arm do
      url "https://static.rust-lang.org/dist/2026-12-24/cargo-1.101.0-aarch64-apple-darwin.tar.xz"
      sha256 "b0605e3bfa84d23e6566f91c8b7451b75f45ea20bb43ebb86c646c48ddfc6d37"
    end
    on_intel do
      url "https://static.rust-lang.org/dist/2026-12-24/cargo-1.101.0-x86_64-apple-darwin.tar.xz"
      sha256 "af6b1252140c0588bb43a0e443844dc7969996afc3212ffcccee4a2fc3d28fa9"
    end
  end

  def install
    toolchain = buildpath/"toolchain"
    resources.each do |component|
      component.stage do
        system "./install.sh", "--prefix=#{toolchain}", "--disable-ldconfig"
      end
    end
    ENV.prepend_path "PATH", toolchain/"bin"
    ENV["CARGO_HOME"] = buildpath/".cargo-home"
    ENV["CARGO_TARGET_DIR"] = buildpath/"target"

    # build.rs archives the guest sources from the pinned Git checkout.
    cd "launcher" do
      system "cargo", "build", "--release", "--locked", "--bins"
    end
    bin.install "target/release/agent"
    app = prefix/"Agent.app"
    (app/"Contents/MacOS").install "target/release/agent-gui"
    (app/"Contents/Info.plist").write <<~PLIST
      <?xml version="1.0" encoding="UTF-8"?>
      <plist version="1.0"><dict>
        <key>CFBundleExecutable</key><string>agent-gui</string>
        <key>CFBundleName</key><string>Agent</string>
        <key>CFBundleIdentifier</key><string>com.viasnake.agent</string>
        <key>CFBundlePackageType</key><string>APPL</string>
        <key>CFBundleShortVersionString</key><string>#{version}</string>
        <key>CFBundleVersion</key><string>#{version}</string>
        <key>CFBundleDevelopmentRegion</key><string>ja</string>
        <key>NSHighResolutionCapable</key><true/>
      </dict></plist>
    PLIST
    [bin/"agent", app].each do |target|
      system "/usr/bin/codesign", "--force", "--sign", "-", target
    end
  end

  def caveats
    <<~EOS
      Open the desktop app with:
        open "#{opt_prefix}/Agent.app"
      To add it to Finder, run once:
        mkdir -p ~/Applications
        ln -s "#{opt_prefix}/Agent.app" ~/Applications/
      Disable Agent's login startup before upgrading. Re-enable it afterwards.
      To update an existing guest, stop it, back it up, and use the desktop VM update.
    EOS
  end

  test do
    assert_match "Agent for Fedora Cloud Base", shell_output("#{bin}/agent --help")
    assert_match "Not initialized", shell_output("#{bin}/agent status")
    app = prefix/"Agent.app"
    assert_predicate app/"Contents/MacOS/agent-gui", :executable?
    assert_equal version.to_s, shell_output(
      "/usr/bin/plutil -extract CFBundleShortVersionString raw -o - '#{app}/Contents/Info.plist'"
    ).strip
    [bin/"agent", app].each do |target|
      system "/usr/bin/codesign", "--verify", "--strict", target
    end
  end
end
