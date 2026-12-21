# frozen_string_literal: true

require "minitest/autorun"
require "tmpdir"
require "fileutils"
require "stringio"
require "spin-frontend"
require "spin_frontend"

class SpinFrontendTest < Minitest::Test
  def with_generator
    Dir.mktmpdir do |root|
      frontend = File.join(root, "frontend")
      road = File.join(root, "road")
      FileUtils.mkdir_p([frontend, road])
      File.write(File.join(frontend, "FILES"), "package.json\npnpm-lock.yaml\n")
      File.write(File.join(frontend, "package.json"), %({"name":"inventory","title":"Inventory"}))
      File.write(File.join(frontend, "pnpm-lock.yaml"), "inventory\n")
      File.write(File.join(road, "FILES"), "README.md\n")
      File.write(File.join(road, "README.md"), "Inventory")
      generator = SpinFrontend::Generator.new(frontend_dir: frontend, road_dir: road, verbatim_files: ["pnpm-lock.yaml"])
      yield generator, root
    end
  end

  def test_generator_contract
    with_generator do |generator, root|
      dest = generator.generate("sample-app", path: root, dry_run: true, out: StringIO.new)
      refute File.exist?(dest)
      generator.generate("sample-app", path: root, out: StringIO.new)
      assert_equal %({"name":"sample-app","title":"SampleApp"}), File.read(File.join(dest, "package.json"))
      assert_equal "inventory\n", File.read(File.join(dest, "pnpm-lock.yaml"))
      assert_equal ["README.md", "frontend/package.json", "frontend/pnpm-lock.yaml"], generator.road_entries.map { |entry| entry[:path] }
      assert_raises(ArgumentError) { generator.generate("sample-app", path: root) }
      assert_raises(ArgumentError) { generator.generate("../escape", path: root) }
    end
  end

  def test_generation_failure_leaves_no_partial_project
    with_generator do |generator, root|
      File.unlink(File.join(root, "frontend", "package.json"))
      assert_raises(Errno::ENOENT) { generator.generate("sample", path: root, out: StringIO.new) }
      assert_equal ["frontend", "road"], Dir.children(root).sort
    end
  end

  def test_adoption_is_guarded_and_repeatable
    Dir.mktmpdir do |root|
      package = File.join(root, "package.json")
      File.write(package, "old")
      args = { additions: {"vite.road.ts" => "config"}, replacement: ["package.json", "old", "new"], out: StringIO.new }
      SpinFrontend::Adoption.apply(root, **args, dry_run: true)
      assert_equal ["package.json"], Dir.children(root)
      SpinFrontend::Adoption.apply(root, **args)
      assert_equal "new", File.read(package)
      assert_equal "config", File.read(File.join(root, "vite.road.ts"))
      SpinFrontend::Adoption.apply(root, **args.merge(replacement: ["package.json", "new", "new"]))
      assert_raises(ArgumentError) { SpinFrontend::Adoption.apply(root, **args) }
      assert_raises(ArgumentError) do
        SpinFrontend::Adoption.apply(root, **args.merge(additions: {"vite.road.ts" => "changed"}, replacement: ["package.json", "new", "new"]))
      end
      assert_equal "config", File.read(File.join(root, "vite.road.ts"))
    end
  end

  def test_road_steps
    Dir.mktmpdir("my apps") do |root|
      assert_equal 2, SpinFrontend.road_next_steps(root).length
      File.write(File.join(root, "road.frontend.json"), "{}")
      assert_equal ["next: cd #{SpinFrontend.quote(root)} && road spin-up"], SpinFrontend.road_next_steps(root)
    end
  end
end
