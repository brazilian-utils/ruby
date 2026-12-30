require_relative 'internal'

module BrazilianUtils
  # Utilities for the CNO (Cadastro Nacional de Obras), which replaced the
  # CEI for construction works and kept its numbering/check-digit rule.
  module CNOUtils
    PATTERN = '00.000.00000/00'
    FORMAT = Internal.layout(2, 3, 5, 2)
    private_constant :PATTERN, :FORMAT

    WEIGHTS = [7, 4, 1, 8, 5, 2, 1, 6, 3, 7, 4].freeze

    # @private
    def self.check_digit(base)
      sum = base.chars.each_with_index.sum { |d, i| d.to_i * WEIGHTS[i] }
      last_two = sum % 100
      combined = (last_two / 10) + (last_two % 10)
      (10 - (combined % 10)) % 10
    end

    private_class_method :check_digit

    # Validates a CNO: same rules as CEIUtils#is_valid.
    #
    # @param value [String, Integer]
    # @return [Boolean]
    def self.is_valid(value)
      return false unless Internal.code?(value) && FORMAT.match?(Internal.trim(value))

      digits = Internal.digits(value)
      return false if digits.chars.uniq.length == 1

      digits[11].to_i == check_digit(digits[0, 11])
    end

    class << self
      alias valid? is_valid
    end

    # Formats a CNO with the mask `00.000.00000/00` (the CEI numbering).
    #
    # @param value [String, Integer]
    # @param options [Hash] `:pad` left-pads with zeros to 12 digits first.
    # @return [String]
    def self.format(value, options = {})
      Internal.mask(Internal.digits(value), PATTERN, Internal.option(options, :pad))
    end

    # Removes CNO formatting and keeps only digits, capped to 12 digits.
    #
    # @param value [String, Integer]
    # @return [String]
    def self.parse(value)
      Internal.digits(value)[0, 12]
    end
  end
end
