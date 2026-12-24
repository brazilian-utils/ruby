module BrazilianUtils
  # Utilities for the Inscrição SUFRAMA, the 9-digit registration of the Manaus
  # Free Trade Zone (`SS.NNNN.LLD`: sector, sequential number, locality and
  # check digit), as field E18 (`ISUF`) of the NF-e reads it.
  module SUFRAMAUtils
    # Largest integer read as a code (2**53 - 1), the limit every
    # Brazilian Utils library shares; a larger one is never a code.
    MAX_INTEGER = 9_007_199_254_740_991
    private_constant :MAX_INTEGER

    # @private
    def self.read_digits(value)
      return value.gsub(/\D/, '') if value.is_a?(String)
      return value.to_s if value.is_a?(Integer) && value.between?(0, MAX_INTEGER)

      ''
    end

    private_class_method :read_digits

    # Modulus 11 with weights 2 to 9 from right to left; 0 when the remainder
    # is 0 or 1.
    #
    # @private
    def self.check_digit(base)
      sum = base.reverse.each_char.with_index.sum { |digit, i| digit.to_i * (2 + i % 8) }
      remainder = sum % 11
      remainder < 2 ? 0 : 11 - remainder
    end

    private_class_method :check_digit

    # Checks the layout and the check digit of an Inscrição SUFRAMA. A value
    # with 8 digits is read with the leading zero of its sector; the sector
    # is never `00`.
    #
    # @param value [String]
    # @return [Boolean]
    def self.is_valid(value)
      return false unless value.is_a?(String)
      return false unless value.strip.match?(%r{\A\d{1,2}[\s.\-/]*\d{4}[\s.\-/]*\d{2}[\s.\-/]*\d\z})

      digits = value.gsub(/\D/, '').rjust(9, '0')
      return false if digits.start_with?('00')

      check_digit(digits[0, 8]) == digits[8].to_i
    end

    class << self
      alias valid? is_valid
    end

    # Formats an Inscrição SUFRAMA as `SS.NNNN.LLD`. The mask is progressive
    # and the value is not validated.
    #
    # @param value [String, Numeric]
    # @param options [Hash] `pad:` (Boolean) left-pads with zeros to 9 digits.
    # @return [String]
    #
    # @example
    #   SUFRAMAUtils.format('101234015') #=> '10.1234.015'
    def self.format(value, options = {})
      digits = read_digits(value)
      return '' if digits.empty?

      digits = digits.rjust(9, '0') if options.is_a?(Hash) && (options[:pad] || options['pad'])
      [digits[0, 2], digits[2, 4], digits[6, 3]].reject { |group| group.to_s.empty? }.join('.')
    end

    # Removes the formatting and keeps only digits, capped to 9 digits
    # (nothing is padded).
    #
    # @param value [String, Numeric]
    # @return [String]
    def self.parse(value)
      read_digits(value)[0, 9]
    end

    # Generates a valid random Inscrição SUFRAMA (9 digits, no mask).
    #
    # @return [String]
    def self.generate
      base = rand(1_000_000..99_999_999).to_s.rjust(8, '0')
      "#{base}#{check_digit(base)}"
    end
  end
end
