require_relative 'internal'

module BrazilianUtils
  # Utilities for the CNS (Cartão Nacional de Saúde) number: 15 digits,
  # definitive (starts with 1 or 2) or provisional (starts with 7, 8 or 9).
  module CNSUtils
    PATTERN = '000 0000 0000 0000'
    FORMAT = Internal.layout(3, 4, 4, 4)
    private_constant :PATTERN, :FORMAT

    # @private
    def self.weighted_sum(digits, weights)
      digits.chars.each_with_index.sum { |d, i| d.to_i * weights[i] }
    end

    private_class_method :weighted_sum

    # @private
    def self.definitive_valid?(digits)
      weights = (5..15).to_a.reverse # [15, 14, ..., 5]
      pis = digits[0, 11]

      sum = weighted_sum(pis, weights)
      resto = sum % 11
      dv = 11 - resto
      dv = 0 if dv == 11

      if dv == 10
        # The sequential becomes "001" (weights 8, 7 and 6), which leaves the
        # base as it is and adds 2 to the sum modulo 11 (DATASUS routine).
        dv2 = 11 - ((sum + 2) % 11)
        digits == "#{pis}001#{dv2}"
      else
        digits == "#{pis}000#{dv}"
      end
    end

    private_class_method :definitive_valid?

    # @private
    def self.provisional_valid?(digits)
      weights = (1..15).to_a.reverse # [15, 14, ..., 1]
      (weighted_sum(digits, weights) % 11).zero?
    end

    private_class_method :provisional_valid?

    # Validates a CNS number: 15 digits.
    #
    # @param value [String, Integer] The bare digits, or the printed
    #   3-4-4-4 groups split by whitespace, `.`, `-` or `/`.
    # @return [Boolean]
    def self.is_valid(value)
      return false unless Internal.code?(value) && FORMAT.match?(Internal.trim(value))

      digits = Internal.digits(value)

      case digits[0]
      when '1', '2'
        definitive_valid?(digits)
      when '7', '8', '9'
        provisional_valid?(digits)
      else
        false
      end
    end

    class << self
      alias valid? is_valid
    end

    # Formats a CNS number into 3-4-4-4 groups separated by spaces.
    #
    # @param value [String, Integer]
    # @param options [Hash] `:pad` left-pads with zeros to 15 digits first.
    # @return [String]
    def self.format(value, options = {})
      Internal.mask(Internal.digits(value), PATTERN, Internal.option(options, :pad))
    end

    # Removes CNS formatting and keeps only digits, capped to 15 digits.
    #
    # @param value [String, Integer]
    # @return [String]
    def self.parse(value)
      Internal.digits(value)[0, 15]
    end
  end
end
