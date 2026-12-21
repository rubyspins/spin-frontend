# frozen_string_literal: true

require_relative "spin_frontend/version"

if RUBY_ENGINE != "spinel"
  require_relative "spin_frontend/generator"
  require_relative "spin_frontend/adoption"
end
