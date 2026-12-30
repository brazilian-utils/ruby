require_relative 'internal'

module BrazilianUtils
  module CPFUtils
    # States of each fiscal region (Região Fiscal of the Receita Federal), by
    # the 9th digit of the CPF; `0` is the 10th region.
    FISCAL_REGION_STATES = {
      '1' => %w[DF GO MT MS TO],
      '2' => %w[AC AP AM PA RO RR],
      '3' => %w[CE MA PI],
      '4' => %w[AL PB PE RN],
      '5' => %w[BA SE],
      '6' => %w[MG],
      '7' => %w[ES RJ],
      '8' => %w[SP],
      '9' => %w[PR SC],
      '0' => %w[RS]
    }.freeze
    private_constant :FISCAL_REGION_STATES

    # Mask of the options form of the formatter.
    PATTERN = '000.000.000-00'
    # Same mask with the digits hidden by `obfuscate:`.
    OBFUSCATED_PATTERN = '***.000.000-**'
    FORMAT = Internal.layout(3, 3, 3, 2)
    private_constant :PATTERN, :OBFUSCATED_PATTERN, :FORMAT

    # FORMATTING
    ############

    # Removes specific symbols from a CPF (Brazilian Individual Taxpayer Number) string.
    #
    # This function takes a CPF string as input and removes all occurrences of
    # the '.', '-' characters from it.
    #
    # @param dirty [String] The CPF string containing symbols to be removed.
    # @return [String] A new string with the specified symbols removed.
    #
    # @example
    #   sieve("123.456.789-01")     #=> "12345678901"
    #   sieve("987-654-321.01")     #=> "98765432101"
    #
    # @note This method should not be used in new code and is only provided for
    #   backward compatibility. Use {remove_symbols} instead.
    def self.sieve(dirty)
      dirty.to_s.delete('.-')
    end

    # Removes specific symbols from a CPF string.
    #
    # This function is an alias for the {sieve} function, offering a more
    # descriptive name.
    #
    # @param dirty [String] The CPF string containing symbols to be removed.
    # @return [String] A new string with the specified symbols removed.
    #
    # @example
    #   remove_symbols("123.456.789-01")   #=> "12345678901"
    #   remove_symbols("987-654-321.01")   #=> "98765432101"
    def self.remove_symbols(dirty)
      sieve(dirty)
    end

    # Formats a CPF for display with visual aid symbols (legacy method).
    #
    # This function takes a numbers-only CPF string as input and adds standard
    # formatting visual aid symbols for display.
    #
    # @param cpf [String] A numbers-only CPF string.
    # @return [String, nil] A formatted CPF string with standard visual aid symbols,
    #   nil if the input is invalid.
    #
    # @example
    #   display("12345678901")   #=> "123.456.789-01"
    #   display("98765432101")   #=> "987.654.321-01"
    #
    # @note This method should not be used in new code and is only provided for
    #   backward compatibility. Use {format_cpf} instead.
    def self.display(cpf)
      return nil unless cpf.to_s.match?(/\A\d{11}\Z/)
      return nil if cpf.chars.uniq.length == 1

      format('%s.%s.%s-%s',
             cpf[0..2],
             cpf[3..5],
             cpf[6..8],
             cpf[9..10])
    end

    # Formats a CPF as `000.000.000-00`. The mask is applied as far as the digits
    # go and the check digits are not verified: use {valid?} for that.
    #
    # @param cpf [String, Integer] A CPF, with or without formatting.
    # @param options [Hash] `:pad` left-pads the digits with zeros to the full
    #   length first; `:obfuscate` hides digits with asterisks
    #   (`***.000.000-**`).
    # @return [String] An empty string when there is no digit to format.
    #
    # @example
    #   format_cpf("82178537464")             #=> "821.785.374-64"
    #   format_cpf("8217")                    #=> "821.7"
    #   format_cpf("8217", pad: true)         #=> "000.000.082-17"
    #   format_cpf("82178537464", obfuscate: true)  #=> "***.785.374-**"
    def self.format_cpf(cpf, options = {})
      pattern = Internal.option(options, :obfuscate) ? OBFUSCATED_PATTERN : PATTERN
      Internal.mask(Internal.digits(cpf), pattern, Internal.option(options, :pad))
    end

    # OPERATIONS
    ############

    # Validates the checksum digits of a CPF.
    #
    # This function checks whether the verifying checksum digits of the given CPF
    # match its base number. The input should be a digit string of the proper length.
    #
    # @param cpf [String] A numbers-only CPF string.
    # @return [Boolean] true if the checksum digits are valid, false otherwise.
    #
    # @example
    #   validate("82178537464")   #=> true
    #   validate("55550207753")   #=> true
    #
    # @note This method should not be used in new code and is only provided for
    #   backward compatibility. Use {valid?} instead.
    def self.validate(cpf)
      return false unless cpf.to_s.match?(/\A\d{11}\Z/)
      return false if cpf.chars.uniq.length == 1

      (0..1).all? do |i|
        hashdigit(cpf, i + 10) == cpf[9 + i].to_i
      end
    end

    # Returns whether or not the verifying checksum digits of the given CPF
    # match its base number.
    #
    # This function does not verify the existence of the CPF; it only
    # validates the format of the string.
    #
    # @param cpf [String] The CPF to be validated, with or without the mask.
    # @return [Boolean] true if the checksum digits match the base number, false otherwise.
    #
    # @example
    #   valid?("82178537464")     #=> true
    #   valid?("821.785.374-64")  #=> true
    #   valid?("00000000000")     #=> false
    #   valid?("821785374-6-4")   #=> false (separators only go between the groups)
    def self.valid?(cpf)
      cpf.is_a?(String) && FORMAT.match?(Internal.trim(cpf)) && validate(Internal.strip_separators(cpf))
    end

    # Generates a random valid CPF digit string.
    #
    # This function generates a random valid CPF string.
    #
    # @param state [String, nil] Optional UF: the 9th digit is then the one of
    #   its fiscal region. An unknown UF is ignored.
    # @return [String] A random valid CPF string.
    #
    # @example
    #   generate()   #=> "10895948109"
    #   generate()   #=> "52837606502"
    def self.generate(state = nil)
      uf = state.to_s.strip.upcase
      region = FISCAL_REGION_STATES.keys.find { |digit| FISCAL_REGION_STATES[digit].include?(uf) }
      base = '0' * 9
      # A CPF with 9 equal digits in its base is never valid.
      base = format('%08d', rand(100_000_000)) + (region || rand(10).to_s) while base.chars.uniq.length == 1
      base + checksum(base)
    end

    # PRIVATE METHODS
    #################

    # Computes the given position checksum digit for a CPF.
    #
    # This function computes the specified position checksum digit for the CPF input.
    # The input needs to contain all elements previous to the position, or the
    # computation will yield the wrong result.
    #
    # @param cpf [String] A CPF string.
    # @param position [Integer] The position to calculate the checksum digit for.
    # @return [Integer] The calculated checksum digit.
    #
    # @example
    #   hashdigit("52599927765", 11)   #=> 5
    #   hashdigit("52599927765", 10)   #=> 6
    #
    # @private
    def self.hashdigit(cpf, position)
      val = cpf.chars.first(position - 1).zip(position.downto(2)).sum do |digit, weight|
        digit.to_i * weight
      end % 11

      val < 2 ? 0 : 11 - val
    end

    # Computes the checksum digits for a given CPF base number.
    #
    # This function calculates the checksum digits for a given CPF base number.
    # The base number should be a digit string of adequate length.
    #
    # @param basenum [String] A digit string of adequate length (9 digits).
    # @return [String] The calculated checksum digits (2 digits).
    #
    # @example
    #   checksum("335451269")   #=> "51"
    #   checksum("382916331")   #=> "26"
    #
    # @private
    def self.checksum(basenum)
      first_digit = hashdigit(basenum, 10).to_s
      second_digit = hashdigit(basenum + first_digit, 11).to_s
      first_digit + second_digit
    end

    private_class_method :hashdigit, :checksum

    # Removes CPF formatting and keeps only digits, capped to 11 digits.
    #
    # @param value [String, Integer] A CPF, with or without formatting.
    # @return [String] The parsed digits.
    #
    # @example
    #   parse("943.895.751-04")  #=> "94389575104"
    def self.parse(value)
      Internal.digits(value)[0, 11]
    end

    # Reads the fields of a CPF, masked (spaces, dots, hyphens and slashes
    # between the groups) or not.
    #
    # @param value [String]
    # @return [Hash, nil] `{ base:, fiscalRegion:, states:, checkDigits: }`, nil
    #   if the CPF is invalid. `states` lists the states of the fiscal region
    #   of the first registration, not of birth or residence.
    #
    # @example
    #   get_info('123.456.789-09')
    #   #=> { base: '12345678', fiscalRegion: '9', states: ['PR', 'SC'], checkDigits: '09' }
    def self.get_info(value)
      return nil unless value.is_a?(String)
      return nil unless value.strip.match?(%r{\A\d{3}[\s.\-/]*\d{3}[\s.\-/]*\d{3}[\s.\-/]*\d{2}\z})

      digits = value.gsub(/\D/, '')
      return nil unless valid?(digits)

      {
        base: digits[0, 8],
        fiscalRegion: digits[8],
        states: FISCAL_REGION_STATES[digits[8]].map(&:dup),
        checkDigits: digits[9, 2]
      }
    end

    class << self
      alias is_valid valid?
    end
  end
end
