# frozen_string_literal: true

require_relative "lib/spin_frontend/version"

Gem::Specification.new do |spec|
  spec.name = "spin-frontend"
  spec.version = SpinFrontend::VERSION
  spec.authors = ["Ruby Spins"]
  spec.summary = "Shared generator and adoption utilities for frontend starter gems"
  spec.description = "Template rendering, atomic project generation and safe existing-project adoption for Ruby Spins frontend starter gems."
  spec.license = "MIT"
  spec.homepage = "https://github.com/rubyspins/spin-frontend"
  spec.metadata = {
    "source_code_uri" => spec.homepage,
    "changelog_uri" => "#{spec.homepage}/blob/main/CHANGELOG.md",
    "rubygems_mfa_required" => "true"
  }
  spec.required_ruby_version = ">= 3.2"
  spec.files = %w[README.md CHANGELOG.md LICENSE spin.toml spin-frontend.rb spin_frontend.rb] +
               Dir.glob("lib/**/*.rb", base: __dir__).sort
  spec.require_paths = ["lib"]
end
