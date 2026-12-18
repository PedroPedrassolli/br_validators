# frozen_string_literal: true

require "simplecov"
SimpleCov.start do
  skip "/test/"
  minimum_coverage 100
end

require "minitest/autorun"
require "br_validators"
