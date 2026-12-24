module BrazilianUtils
  # Utilities for the GTIN (Global Trade Item Number), the bar code number of
  # GS1: GTIN-8, GTIN-12 (UPC), GTIN-13 (EAN) and GTIN-14.
  module GTINUtils
    LENGTHS = [8, 12, 13, 14].freeze

    # GS1 prefixes of the companies registered at GS1 Brasil.
    BRAZILIAN_PREFIXES = %w[789 790].freeze

    # Modulus 10 of GS1: weights 3 and 1 from right to left.
    #
    # @private
    def self.check_digit(base)
      sum = base.reverse.each_char.with_index.sum { |digit, i| digit.to_i * (i.even? ? 3 : 1) }
      -sum % 10
    end

    private_class_method :check_digit

    # Checks the length and the check digit of a GTIN. A GTIN has no mask, so
    # any separator makes it invalid; so does an all-zero value.
    #
    # @param value [String]
    # @param options [Hash] `lengths:` (Array<Integer>) the accepted lengths,
    #   among 8, 12, 13 and 14; all of them by default.
    # @return [Boolean]
    #
    # @example
    #   GTINUtils.is_valid('7891000315507')                #=> true
    #   GTINUtils.is_valid('7891000315507', lengths: [14]) #=> false
    def self.is_valid(value, options = {})
      return false unless value.is_a?(String)

      digits = value.strip
      return false unless digits.match?(/\A\d+\z/) && !digits.match?(/\A0+\z/)
      return false unless LENGTHS.include?(digits.length)

      lengths = options[:lengths] || options['lengths'] if options.is_a?(Hash)
      return false if lengths.is_a?(Array) && !lengths.include?(digits.length)

      check_digit(digits[0..-2]) == digits[-1].to_i
    end

    class << self
      alias valid? is_valid
    end

    # Reads the fields of a GTIN.
    #
    # @param value [String]
    # @return [Hash, nil] `{ type:, length:, prefix:, isBrazilian:,
    #   isRestrictedCirculation:, checkDigit: }`, nil if the GTIN is invalid.
    #   `prefix` is the 3-digit GS1 prefix; `isBrazilian` tells that the code
    #   was licensed by GS1 Brasil, not that the product was made in Brazil.
    #
    # @example
    #   GTINUtils.get_info('7891000315507')
    #   #=> { type: 'GTIN-13', length: 13, prefix: '789', isBrazilian: true,
    #   #     isRestrictedCirculation: false, checkDigit: 7 }
    def self.get_info(value)
      return nil unless is_valid(value)

      digits = value.strip
      normalized = digits.rjust(14, '0')
      gs1_8 = normalized[1, 5] == '00000'
      prefix = normalized[gs1_8 ? 6 : 1, 3]
      {
        type: "GTIN-#{digits.length}",
        length: digits.length,
        prefix: prefix,
        isBrazilian: BRAZILIAN_PREFIXES.include?(prefix),
        isRestrictedCirculation: prefix.match?(gs1_8 ? /\A[02]/ : /\A(?:02|04|2)/),
        checkDigit: digits[-1].to_i
      }
    end
  end
end
