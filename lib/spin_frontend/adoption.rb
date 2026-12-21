# frozen_string_literal: true

require "tempfile"

module SpinFrontend
  # Applies an additive file and a guarded replacement to an existing project.
  # All paths are root-level filenames. Matching existing files make retries safe.
  module Adoption
    module_function

    def apply(root, additions:, replacement:, dry_run: false, out: $stdout)
      root = File.realpath(root)
      name, original, updated = replacement
      names = [*additions.keys, name]
      unless names.uniq == names && names.all? { |path| SpinFrontend.safe_relative?(path) && !path.include?("/") }
        raise ArgumentError, "adoption files must be distinct project-root filenames"
      end

      target = File.join(root, name)
      pending = additions.reject do |path, content|
        file = File.join(root, path)
        next false unless File.exist?(file) || File.symlink?(file)
        unless File.file?(file) && !File.symlink?(file) && File.binread(file) == content
          raise ArgumentError, "refusing to overwrite existing #{path}"
        end
        true
      end
      verify_original(target, original)

      pending.each_key { |path| out.puts "#{dry_run ? "would create" : "create"} #{path}" }
      if updated != original
        out.puts "#{dry_run ? "would update" : "update"} #{name}"
      end
      return root if dry_run || (pending.empty? && updated == original)

      lock = File.join(root, ".spin-frontend-adoption.lock")
      begin
        Dir.mkdir(lock)
      rescue Errno::EEXIST
        raise ArgumentError, "adoption already in progress in #{root}"
      end
      created = []
      begin
        verify_original(target, original)
        pending.each do |path, content|
          file = File.join(root, path)
          # Exclusive creation avoids overwriting edits made after validation.
          File.open(file, File::WRONLY | File::CREAT | File::EXCL) do |output|
            created << file
            output.binmode
            output.write(content)
          end
        end
        if updated != original
          Tempfile.create([".spin-frontend-", ".tmp"], root) do |tmp|
            tmp.binmode
            tmp.write(updated)
            tmp.flush
            File.chmod(File.stat(target).mode & 0o777, tmp.path)
            verify_original(target, original)
            File.rename(tmp.path, target)
          end
        end
      rescue Exception
        created.each { |file| File.unlink(file) }
        raise
      ensure
        Dir.rmdir(lock)
      end
      root
    end

    def verify_original(target, original)
      unless File.file?(target) && !File.symlink?(target) && File.binread(target) == original
        raise ArgumentError, "refusing to replace changed file: #{File.basename(target)}"
      end
    end
  end
end
