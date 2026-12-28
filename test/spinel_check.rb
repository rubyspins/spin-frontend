# frozen_string_literal: true

require "spin_frontend"

raise "bad version" unless SpinFrontend::VERSION == "0.1.0"

puts "spin_frontend #{SpinFrontend::VERSION}: ok"
