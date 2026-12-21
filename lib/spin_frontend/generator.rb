# frozen_string_literal: true

require "fileutils"
require "tmpdir"

module SpinFrontend
  # Shared offline generator. Framework gems supply their own template directories.
  class Generator
    NAME = /\A[a-z][a-z0-9_-]{0,39}\z/

    def initialize(frontend_dir:, road_dir:, verbatim_files: [])
      @frontend_dir = frontend_dir
      @road_dir = road_dir
      @verbatim_files = verbatim_files
    end

    def list_files(dir)
      File.readlines(File.join(dir, "FILES"), chomp: true)
          .reject { |line| line.empty? || line.start_with?("#") }
    end

    def frontend_entries
      entries(@frontend_dir)
    end

    def road_entries
      entries(@road_dir) + frontend_entries.map do |entry|
        entry.merge(path: File.join("frontend", entry[:path]))
      end
    end

    def camel(name)
      name.split(/[-_]/).map(&:capitalize).join
    end

    def render(text, name)
      text.gsub("Inventory", camel(name)).gsub("inventory", name)
    end

    def generate(name, path: Dir.pwd, dry_run: false, out: $stdout)
      unless NAME.match?(name)
        raise ArgumentError, "a project name is lowercase letters, digits, - and _, starting with a letter, up to 40 (got #{name.inspect})"
      end
      raise ArgumentError, "no such directory: #{path}" unless File.directory?(path)

      parent = File.expand_path(path)
      dest = File.join(parent, name)
      refuse_existing(dest)
      files = frontend_entries
      out.puts "#{dry_run ? "would create" : "create"} #{dest}"
      files.each { |entry| out.puts "  #{entry[:path]}" }
      return dest if dry_run

      # A per-destination directory lock serializes concurrent generators.
      lock = File.join(parent, ".#{name}.spin-frontend.lock")
      begin
        Dir.mkdir(lock)
      rescue Errno::EEXIST
        raise ArgumentError, "generation already in progress for #{dest}"
      end
      begin
        refuse_existing(dest)
        staging = Dir.mktmpdir(".#{name}.spin-frontend-", parent)
        begin
          files.each do |entry|
            target = File.join(staging, entry[:path])
            FileUtils.mkdir_p(File.dirname(target))
            content = File.binread(entry[:source])
            content = render(content, name) unless entry[:verbatim]
            File.binwrite(target, content)
            File.chmod(File.stat(entry[:source]).mode & 0o777, target)
          end
          refuse_existing(dest)
          File.chmod(0o777 & ~File.umask, staging)
          File.rename(staging, dest)
        ensure
          FileUtils.rm_rf(staging)
        end
      ensure
        Dir.rmdir(lock)
      end

      out.puts "next: cd #{SpinFrontend.quote(dest)} && pnpm install --frozen-lockfile && pnpm dev"
      dest
    end

    private

    def entries(dir)
      list_files(dir).map do |rel|
        unless SpinFrontend.safe_relative?(rel)
          raise ArgumentError, "invalid template path: #{rel}"
        end
        {
          path: rel,
          source: File.join(dir, rel),
          verbatim: @verbatim_files.include?(rel)
        }
      end
    end

    def refuse_existing(dest)
      if File.exist?(dest) || File.symlink?(dest)
        raise ArgumentError, "#{dest} exists already: choose another name or --path"
      end
    end
  end

  def self.safe_relative?(path)
    path.is_a?(String) && !path.empty? && !path.include?("\\") &&
      path.split("/", -1).none? { |part| ["", ".", ".."].include?(part) }
  end

  def self.quote(path)
    return path if path.match?(/\A[a-zA-Z0-9_\.\/\-]+\z/)
    %("#{path.gsub(/["\\\$\x60]/) { |char| "\\" + char }}")
  end

  # Common instructions for adapters following Road's default frontend contract.
  def self.road_next_steps(dest)
    shown = quote(dest)
    return ["next: cd #{shown} && road spin-up"] if File.file?(File.join(dest, "road.frontend.json"))

    frontend = quote(File.join(dest, "frontend"))
    [
      "next: cd #{shown} && bundle install && bundle exec ruby server.rb migrate && bundle exec road server --port 4593",
      "frontend: cd #{frontend} && pnpm install --frozen-lockfile && pnpm dev"
    ]
  end
end
