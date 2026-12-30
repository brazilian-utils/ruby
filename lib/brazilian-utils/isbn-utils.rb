require 'json'

module BrazilianUtils
  # Utilities for the ISBN-13 (International Standard Book Number). The
  # hyphenation follows the ranges the International ISBN Agency publishes
  # (RangeMessage of 27 September 2026).
  module ISBNUtils
    DATA_FILE = File.join(File.dirname(__FILE__), 'data', 'isbn_ranges.json')

    # @private
    def self.load_data
      @data ||= JSON.parse(File.read(DATA_FILE, encoding: 'UTF-8'), freeze: true)
    end

    private_class_method :load_data

    # Modulus 10 of GS1: weights 3 and 1 from right to left.
    #
    # @private
    def self.check_digit(base)
      sum = base.reverse.each_char.with_index.sum { |digit, i| digit.to_i * (i.even? ? 3 : 1) }
      -sum % 10
    end

    private_class_method :check_digit

    # Length of the element that starts the digits, from the ranges
    # `[last value, length]` over their first 7 digits.
    #
    # @private
    def self.element_length(ranges, digits)
      value = digits.ljust(7, '0')[0, 7].to_i
      ranges.find { |last, _| value <= last }.last
    end

    private_class_method :element_length

    # Checks the prefix (978 or 979) and the check digit of an ISBN-13. Any
    # run of spaces, dots, hyphens and slashes may be between the digits.
    # ISBN-10 and ISMN (979-0) are rejected.
    #
    # @param value [String]
    # @return [Boolean]
    def self.is_valid(value)
      return false unless value.is_a?(String)
      return false unless value.strip.match?(%r{\A9[\s.\-/]*7[\s.\-/]*[89](?:[\s.\-/]*\d){10}\z})

      digits = value.gsub(/\D/, '')
      !digits.start_with?('9790') && check_digit(digits[0, 12]) == digits[12].to_i
    end

    class << self
      alias valid? is_valid
    end

    # Splits an ISBN-13 in its elements.
    #
    # @param value [String]
    # @return [Hash, nil] `{ isbn:, prefix:, registrationGroup:, registrant:,
    #   publication:, checkDigit:, agency:, isBrazilian: }`, nil if the ISBN is
    #   invalid or in a range not assigned yet.
    #
    # @example
    #   ISBNUtils.get_info('9788535902778')
    #   #=> { isbn: '9788535902778', prefix: '978', registrationGroup: '85', registrant: '359',
    #   #     publication: '0277', checkDigit: 8, agency: 'Brazil', isBrazilian: true }
    def self.get_info(value)
      return nil unless is_valid(value)

      isbn = parse(value)
      prefix = isbn[0, 3]
      body = isbn[3, 9]
      group_code = body[0, element_length(load_data['prefixes'][prefix], body)]
      group = load_data['groups']["#{prefix}-#{group_code}"]
      return nil unless group

      rest = body[group_code.length..-1]
      registrant_length = element_length(group['ranges'], rest)
      return nil if registrant_length.zero?

      {
        isbn: isbn,
        prefix: prefix,
        registrationGroup: group_code,
        registrant: rest[0, registrant_length],
        publication: rest[registrant_length..-1],
        checkDigit: isbn[12].to_i,
        agency: group['agency'],
        isBrazilian: group['agency'] == 'Brazil'
      }
    end

    # Formats an ISBN-13 with hyphens between its elements.
    #
    # @param value [String]
    # @return [String] An empty string when {get_info} returns nil: the
    #   position of the hyphens depends on the ranges.
    #
    # @example
    #   ISBNUtils.format('9788535902778') #=> '978-85-359-0277-8'
    def self.format(value)
      info = get_info(value)
      return '' unless info

      info.values_at(:prefix, :registrationGroup, :registrant, :publication, :checkDigit).join('-')
    end

    # Removes ISBN formatting and keeps only digits, capped to 13 digits.
    #
    # @param value [String]
    # @return [String]
    def self.parse(value)
      return '' unless value.is_a?(String)

      value.gsub(/\D/, '')[0, 13]
    end
  end
end
