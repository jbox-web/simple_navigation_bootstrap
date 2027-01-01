# frozen_string_literal: true

require 'spec_helper'

# A non-main Ractor may only read shareable constants.
# JRuby and TruffleRuby have no Ractor at all; Ractor#value, which the example
# running code inside a Ractor relies on, came with Ruby 4.0.
ractor_value = defined?(Ractor) && Ractor.method_defined?(:value)

RSpec.describe 'Ractor compatibility', if: defined?(Ractor) do # rubocop:disable RSpec/DescribeClass
  around do |example|
    experimental = Warning[:experimental]
    Warning[:experimental] = false
    example.run
  ensure
    Warning[:experimental] = experimental
  end

  it 'exposes a shareable version string' do
    expect(Ractor.shareable?(SimpleNavigationBootstrap::VERSION::STRING)).to be(true)
  end

  it 'reads the version inside a non-main Ractor', if: ractor_value do
    version = Ractor.new { SimpleNavigationBootstrap::VERSION::STRING }.value

    expect(version).to match(/\A\d+\.\d+\.\d+/)
  end
end
