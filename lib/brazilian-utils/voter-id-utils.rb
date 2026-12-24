# frozen_string_literal: true

require_relative 'internal'

module BrazilianUtils
  module VoterIdUtils
    # Mask of the options form of the formatter.
    PATTERN = '0000 0000 00 00'
    # Same mask with the digits hidden by `obfuscate:`.
    OBFUSCATED_PATTERN = '***0 0000 00 **'
    FORMAT = /\A#{Internal::SEPARATORS}(?:(?:\d{1,4}#{Internal::SEPARATORS})?\d{4}|\d{1,3})#{Internal::SEPARATORS}\d{2}#{Internal::SEPARATORS}\d{2}#{Internal::SEPARATORS}\z/.freeze
    private_constant :PATTERN, :OBFUSCATED_PATTERN, :FORMAT

    # UF codes mapping to federative union numbers
    UF_CODES = {
      'SP' => '01', 'MG' => '02', 'RJ' => '03', 'RS' => '04',
      'BA' => '05', 'PR' => '06', 'CE' => '07', 'PE' => '08',
      'SC' => '09', 'GO' => '10', 'MA' => '11', 'PB' => '12',
      'PA' => '13', 'ES' => '14', 'PI' => '15', 'RN' => '16',
      'AL' => '17', 'MT' => '18', 'MS' => '19', 'DF' => '20',
      'SE' => '21', 'AM' => '22', 'RO' => '23', 'AC' => '24',
      'AP' => '25', 'RR' => '26', 'TO' => '27', 'ZZ' => '28'
    }.freeze

    # Check if a Brazilian voter ID number is valid.
    #
    # @param voter_id [String] The voter ID to validate, with or without
    #   separators. The zeros on the left may be missing.
    # @return [Boolean] true if valid, false otherwise
    def self.is_valid_voter_id(voter_id)
      return false unless voter_id.is_a?(String) && FORMAT.match?(voter_id)

      digits = Internal.strip_separators(voter_id).rjust(12, '0')
      federative_union = get_federative_union(digits)
      return false unless is_federative_union_valid?(federative_union)

      vd1 = calculate_vd1(get_sequential_number(digits), federative_union)
      get_verifying_digits(digits) == "#{vd1}#{calculate_vd2(federative_union, vd1)}"
    end

    class << self
      # Alias for is_valid_voter_id
      alias valid_voter_id? is_valid_voter_id
    end

    # Formats a voter ID as `0000 0000 00 00`. The mask is applied as far as the
    # digits go and the check digits are not verified: use {is_valid_voter_id}
    # for that.
    #
    # @param voter_id [String, Integer] A voter ID, with or without formatting.
    # @param options [Hash] `:pad` left-pads the digits with zeros to the full
    #   length first; `:obfuscate` hides digits with asterisks
    #   (`***0 0000 00 **`).
    # @return [String] An empty string when there is no digit to format.
    #
    # @example
    #   format_voter_id("123456780124")  #=> "1234 5678 01 24"
    #   format_voter_id("123456")        #=> "1234 56"
    def self.format_voter_id(voter_id, options = {})
      pattern = Internal.option(options, :obfuscate) ? OBFUSCATED_PATTERN : PATTERN
      Internal.mask(Internal.digits(voter_id), pattern, Internal.option(options, :pad))
    end

    class << self
      # Alias for format_voter_id
      alias format format_voter_id
    end

    # Generate a random valid Brazilian voter ID.
    #
    # @param federative_union [String] The UF code (e.g., "SP", "MG", "ZZ")
    # @return [String, nil] A valid voter ID or nil if UF is invalid
    def self.generate(federative_union = 'ZZ')
      federative_union = federative_union.upcase
      return nil unless UF_CODES.key?(federative_union)

      uf_number = UF_CODES[federative_union]
      return nil unless is_federative_union_valid?(uf_number)

      # Generate random 8-digit sequential number
      # (uses rjust, not Kernel#format, since `format` is aliased to
      # format_voter_id on this module's singleton class below)
      sequential_number = rand(0..99_999_999).to_s.rjust(8, '0')

      # Calculate verification digits
      vd1 = calculate_vd1(sequential_number, uf_number)
      vd2 = calculate_vd2(uf_number, vd1)

      "#{sequential_number}#{uf_number}#{vd1}#{vd2}"
    end

    # PRIVATE METHODS
    #################

    # Extract the sequential number (first 8 digits).
    def self.get_sequential_number(voter_id)
      voter_id[0..7]
    end

    # Extract the federative union (2 digits before last 2 digits).
    def self.get_federative_union(voter_id)
      voter_id[-4..-3]
    end

    # Extract the verifying digits (last 2 digits).
    def self.get_verifying_digits(voter_id)
      voter_id[-2..-1]
    end

    # Check if the federative union is valid (between '01' and '28').
    def self.is_federative_union_valid?(federative_union)
      num = federative_union.to_i
      num >= 1 && num <= 28
    end

    # Calculate the first verifying digit.
    #
    # @param sequential_number [String] First 8 digits
    # @param federative_union [String] 2-digit UF code
    # @return [Integer] The first verification digit
    def self.calculate_vd1(sequential_number, federative_union)
      # Weights: 2, 3, 4, 5, 6, 7, 8, 9
      weights = (2..9).to_a

      sum = sequential_number.chars.each_with_index.sum do |digit, index|
        digit.to_i * weights[index]
      end

      rest = sum % 11
      vd1 = rest

      # Edge case: rest == 0 and federative_union is SP ('01') or MG ('02')
      vd1 = 1 if rest == 0 && ['01', '02'].include?(federative_union)

      # Edge case: rest == 10
      vd1 = 0 if rest == 10

      vd1
    end

    # Calculate the second verifying digit.
    #
    # @param federative_union [String] 2-digit UF code
    # @param vd1 [Integer] First verification digit
    # @return [Integer] The second verification digit
    def self.calculate_vd2(federative_union, vd1)
      # Weights: 7, 8, 9
      sum = (federative_union[0].to_i * 7) +
            (federative_union[1].to_i * 8) +
            (vd1 * 9)

      rest = sum % 11
      vd2 = rest

      # Edge case: rest == 0 and federative_union is SP ('01') or MG ('02')
      vd2 = 1 if rest == 0 && ['01', '02'].include?(federative_union)

      # Edge case: rest == 10
      vd2 = 0 if rest == 10

      vd2
    end

    private_class_method :get_sequential_number, :get_federative_union, :get_verifying_digits,
                         :is_federative_union_valid?, :calculate_vd1, :calculate_vd2

    # Removes the voter ID formatting symbols (spaces), keeping everything else.
    #
    # @param value [String] A voter ID, with or without spacing.
    # @return [String] The value with spaces removed.
    #
    # @example
    #   remove_symbols("1234 5678 01 24")  #=> "123456780124"
    def self.remove_symbols(value)
      return '' unless value.is_a?(String)

      value.gsub(/\s/, '')
    end

    # Removes voter ID formatting and keeps only digits, capped to 12 digits.
    #
    # @param value [String, Integer] A voter ID, with or without formatting.
    # @return [String] The parsed digits.
    #
    # @example
    #   parse("1234 5678 01 24")     #=> "123456780124"
    def self.parse(value)
      Internal.digits(value)[0, 12]
    end

    # Reads the fields of a voter ID, masked or not. A value issued without
    # the leading zeros of its sequential number is read with them.
    #
    # @param value [String]
    # @return [Hash, nil] `{ sequentialNumber:, federativeUnion:, stateCode:, checkDigits: }`,
    #   nil if the voter ID is invalid. `stateCode` is nil for `28` (voters
    #   abroad).
    #
    # @example
    #   get_info('1023 8501 06 71')
    #   #=> { sequentialNumber: '10238501', federativeUnion: '06', stateCode: 'PR', checkDigits: '71' }
    def self.get_info(value)
      return nil unless is_valid_voter_id(value)

      digits = Internal.strip_separators(value).rjust(12, '0')
      state = UF_CODES.key(digits[8, 2])
      {
        sequentialNumber: digits[0, 8],
        federativeUnion: digits[8, 2],
        stateCode: state == 'ZZ' ? nil : state,
        checkDigits: digits[10, 2]
      }
    end
  end
end
