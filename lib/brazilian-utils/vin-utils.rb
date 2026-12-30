require_relative 'internal'

module BrazilianUtils
  # Utilities for validating a VIN (chassi) structurally: 17 characters and
  # none of the excluded letters `I`, `O`, `Q`.
  #
  # Brazilian rules do not mandate the check digit at position 9 (the North
  # American rule), so many Brazilian-built VINs fail it: it is only checked on
  # demand.
  module VINUtils
    TRANSLITERATION = {
      'A' => 1, 'B' => 2, 'C' => 3, 'D' => 4, 'E' => 5, 'F' => 6, 'G' => 7, 'H' => 8,
      'J' => 1, 'K' => 2, 'L' => 3, 'M' => 4, 'N' => 5, 'P' => 7, 'R' => 9,
      'S' => 2, 'T' => 3, 'U' => 4, 'V' => 5, 'W' => 6, 'X' => 7, 'Y' => 8, 'Z' => 9
    }.freeze

    WEIGHTS = [8, 7, 6, 5, 4, 3, 2, 10, 0, 9, 8, 7, 6, 5, 4, 3, 2].freeze

    EXCLUDED_LETTERS = %w[I O Q].freeze

    # Characters the model year, at position 10, never has.
    EXCLUDED_MODEL_YEARS = %w[U Z 0].freeze
    private_constant :EXCLUDED_MODEL_YEARS

    # Validates a VIN structurally.
    #
    # @param value [String] Case-insensitive.
    # @param options [Hash] `:checkDigit` (Boolean, default false) also checks the
    #   model year and the check digit of the North American rule.
    # @return [Boolean]
    def self.is_valid(value, options = {})
      return false unless value.is_a?(String)

      vin = Internal.trim(value)
      return false unless vin.match?(/\A[A-Za-z0-9]{17}\z/)

      vin = vin.upcase
      return false if EXCLUDED_LETTERS.any? { |l| vin.include?(l) }
      return false if vin.chars.uniq.length == 1
      return true unless Internal.option(options, :checkDigit)
      return false if EXCLUDED_MODEL_YEARS.include?(vin[9])

      values = vin.chars.map { |c| c.match?(/\d/) ? c.to_i : TRANSLITERATION[c] }

      sum = values.each_with_index.sum { |v, i| v * WEIGHTS[i] }
      remainder = sum % 11
      check_char = remainder == 10 ? 'X' : remainder.to_s

      vin[8] == check_char
    end

    class << self
      alias valid? is_valid
    end
  end
end
