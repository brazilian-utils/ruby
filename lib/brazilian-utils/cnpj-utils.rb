require_relative 'internal'

module BrazilianUtils
  module CNPJUtils
    # Mask of the options form of the formatter.
    PATTERN = '00.000.000/0000-00'
    # Same mask with the digits hidden by `obfuscate:`.
    OBFUSCATED_PATTERN = '**.000.000/0000-**'
    NUMERIC_FORMAT = Internal.layout(2, 3, 3, 4, 2)
    ALPHANUMERIC_FORMAT = /\A#{[2, 3, 3, 4].map { |size| "[0-9A-Z]{#{size}}" }.join(Internal::SEPARATORS)}#{Internal::SEPARATORS}\d{2}\z/i.freeze
    private_constant :PATTERN, :OBFUSCATED_PATTERN, :NUMERIC_FORMAT, :ALPHANUMERIC_FORMAT

    # FORMATTING
    ############

    # Removes specific symbols from a CNPJ (Brazilian Company Registration Number) string.
    #
    # This function takes a CNPJ string as input and removes all occurrences of
    # the '.', '/' and '-' characters from it.
    #
    # @param dirty [String] The CNPJ string containing symbols to be removed.
    # @return [String] A new string with the specified symbols removed.
    #
    # @example
    #   sieve("12.345/6789-01")     #=> "12345678901"
    #   sieve("98/76.543-2101")     #=> "98765432101"
    #
    # @note This method should not be used in new code and is only provided for
    #   backward compatibility. Use {remove_symbols} instead.
    def self.sieve(dirty)
      dirty.to_s.delete('./-')
    end

    # Removes specific symbols from a CNPJ string.
    #
    # This function is an alias for the {sieve} function, offering a more
    # descriptive name.
    #
    # @param dirty [String] The dirty string containing symbols to be removed.
    # @return [String] A new string with the specified symbols removed.
    #
    # @example
    #   remove_symbols("12.345/6789-01")   #=> "12345678901"
    #   remove_symbols("98/76.543-2101")   #=> "98765432101"
    def self.remove_symbols(dirty)
      sieve(dirty)
    end

    # Formats a CNPJ string for visual display (legacy method).
    #
    # Will format an adequately formatted numbers-only CNPJ string,
    # adding in standard formatting visual aid symbols for display.
    #
    # @param cnpj [String] The CNPJ string to be formatted for display.
    # @return [String, nil] The formatted CNPJ with visual aid symbols if it's valid,
    #   nil if it's not valid.
    #
    # @example
    #   display("12345678901234")   #=> "12.345.678/9012-34"
    #   display("98765432100100")   #=> "98.765.432/1001-00"
    #
    # @note This method should not be used in new code and is only provided for
    #   backward compatibility. Use {format_cnpj} instead.
    def self.display(cnpj)
      return nil unless cnpj.to_s.match?(/\A\d{14}\Z/)
      return nil if cnpj.chars.uniq.length == 1

      format('%s.%s.%s/%s-%s',
             cnpj[0..1],
             cnpj[2..4],
             cnpj[5..7],
             cnpj[8..11],
             cnpj[12..13])
    end

    # Formats a CNPJ as `00.000.000/0000-00`. The mask is applied as far as the
    # value goes and the check digits are not verified: use {valid?} for that.
    #
    # @param cnpj [String, Integer] A CNPJ, with or without formatting.
    # @param options [Hash] `:pad` left-pads the digits with zeros to the full
    #   length first; `:obfuscate` hides digits with asterisks
    #   (`**.000.000/0000-**`).
    #   `version: 2` keeps the letters of an alphanumeric CNPJ.
    # @return [String] An empty string when there is nothing to format.
    #
    # @example
    #   format_cnpj("03560714000142")             #=> "03.560.714/0001-42"
    #   format_cnpj("035607")                     #=> "03.560.7"
    #   format_cnpj("12ABC34501DE35", version: 2)  #=> "12.ABC.345/01DE-35"
    def self.format_cnpj(cnpj, options = {})
      pattern = Internal.option(options, :obfuscate) ? OBFUSCATED_PATTERN : PATTERN
      Internal.mask(sanitize(cnpj, options), pattern, Internal.option(options, :pad))
    end

    # OPERATIONS
    ############

    # Validates a CNPJ by comparing its verifying checksum digits to its base number.
    #
    # This function checks the validity of a CNPJ by comparing its verifying
    # checksum digits to its base number. The input should be a string of digits
    # with the appropriate length.
    #
    # @param cnpj [String] The CNPJ to be validated.
    # @return [Boolean] true if the checksum digits match the base number, false otherwise.
    #
    # @example
    #   validate("03560714000142")   #=> true
    #   validate("00111222000133")   #=> false
    #
    # @note This method should not be used in new code and is only provided for
    #   backward compatibility. Use {valid?} instead.
    def self.validate(cnpj)
      return false unless cnpj.to_s.match?(/\A\d{14}\Z/)
      return false if cnpj.chars.uniq.length == 1

      (0..1).all? do |i|
        hashdigit(cnpj, i + 13) == cnpj[12 + i].to_i
      end
    end

    # Returns whether or not the verifying checksum digits of the given CNPJ
    # match its base number.
    #
    # This function does not verify the existence of the CNPJ; it only
    # validates the format of the string.
    #
    # @param cnpj [String] The CNPJ to be validated, with or without the mask.
    # @param version [Integer] `1` (default) validates the classic
    #   all-numeric CNPJ; `2` also validates the alphanumeric CNPJ introduced by
    #   IN RFB 2.119. An options Hash (`{ version: 2 }`) works too.
    # @return [Boolean] true if the checksum digits match the base number, false otherwise.
    #
    # @example
    #   valid?("03560714000142")           #=> true
    #   valid?("03.560.714/0001-42")       #=> true
    #   valid?("00111222000133")           #=> false
    #   valid?("12ABC34501DE35", version: 2)
    def self.valid?(cnpj, options = nil, version: 1)
      return false unless cnpj.is_a?(String)

      version = Internal.option(options, :version) || version
      text = Internal.trim(cnpj)
      digits = Internal.strip_separators(text)
      return validate(digits) if NUMERIC_FORMAT.match?(text)

      version == 2 && ALPHANUMERIC_FORMAT.match?(text) && valid_v2?(digits)
    end

    # Generates a random valid CNPJ digit string.
    #
    # An optional branch number parameter can be given; it defaults to 1
    # (v1) or a random branch 1-9999 (v2, when not given).
    #
    # @param branch [Integer, nil] An optional branch number to be included
    #   in the CNPJ.
    # @param version [Integer] `1` (default) generates the classic
    #   all-numeric CNPJ; `2` generates the alphanumeric CNPJ.
    # @param params [Integer, Hash, nil] The version alone, or a Hash with
    #   `branch:` and `version:`, as an alternative to the keywords.
    # @return [String] A randomly generated valid CNPJ string.
    #
    # @example
    #   generate()               #=> "30180536000105"
    #   generate(branch: 1234)   #=> "01745284123455"
    #   generate(version: 2)     #=> "12ABC34501DE35"
    def self.generate(params = nil, branch: nil, version: 1)
      if params.is_a?(Hash)
        branch = params[:branch] || params['branch'] || branch
        version = params[:version] || params['version'] || version
      elsif params
        version = params
      end
      return generate_v2(branch) if version.to_i == 2

      branch_num = branch.nil? ? 1 : branch % 10_000
      branch_num = 1 if branch_num.zero?
      branch_str = branch_num.to_s.rjust(4, '0')
      base = format('%08d', rand(100_000_000)) + branch_str

      base + checksum(base)
    end

    # V2 (ALPHANUMERIC, IN RFB 2.119)
    #################################

    # Characters usable in the alphanumeric CNPJ's base (positions 0-11).
    V2_CHARSET = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ'.freeze

    V2_WEIGHTS_DV1 = [5, 4, 3, 2, 9, 8, 7, 6, 5, 4, 3, 2].freeze
    V2_WEIGHTS_DV2 = [6, 5, 4, 3, 2, 9, 8, 7, 6, 5, 4, 3, 2].freeze

    # Maps a base-36 character (`0`-`9`, `A`-`Z`) to its numeric value for
    # the v2 checksum: `'0'`..`'9'` -> 0..9, `'A'`..`'Z'` -> 17..42 (its
    # ASCII code minus 48).
    #
    # @private
    def self.v2_char_value(char)
      char.ord - 48
    end

    private_class_method :v2_char_value

    # Computes a single modulus-11 check digit over `chars` (a String of
    # `0`-`9`/`A`-`Z` characters) using the given per-position weights.
    #
    # @private
    def self.v2_hashdigit(chars, weights)
      sum = chars.chars.each_with_index.sum { |c, i| v2_char_value(c) * weights[i] }
      mod = sum % 11
      mod < 2 ? 0 : 11 - mod
    end

    private_class_method :v2_hashdigit

    # Validates a 14-character alphanumeric CNPJ (case-insensitive).
    #
    # @param cnpj [String]
    # @return [Boolean]
    #
    # @private
    def self.valid_v2?(cnpj)
      upper = cnpj.to_s.upcase
      return false unless upper.match?(/\A[0-9A-Z]{14}\z/)

      dv1 = v2_hashdigit(upper[0, 12], V2_WEIGHTS_DV1)
      return false unless dv1 == v2_char_value(upper[12])

      dv2 = v2_hashdigit(upper[0, 13], V2_WEIGHTS_DV2)
      dv2 == v2_char_value(upper[13])
    end

    private_class_method :valid_v2?

    # Generates a random valid alphanumeric (v2) CNPJ.
    #
    # @param branch [Integer, nil] An optional branch number (1-9999); a
    #   random one is used when not given.
    # @return [String]
    #
    # @private
    def self.generate_v2(branch = nil)
      branch_num = branch.nil? ? rand(1..9999) : branch % 10_000
      branch_num = 1 if branch_num.zero?
      branch_str = branch_num.to_s.rjust(4, '0')

      base8 = Array.new(8) { V2_CHARSET[rand(V2_CHARSET.length)] }.join
      base12 = base8 + branch_str

      dv1 = v2_hashdigit(base12, V2_WEIGHTS_DV1)
      dv2 = v2_hashdigit(base12 + dv1.to_s, V2_WEIGHTS_DV2)

      "#{base12}#{dv1}#{dv2}"
    end

    private_class_method :generate_v2

    # PRIVATE METHODS
    #################

    # Calculates the checksum digit at the given position for the provided CNPJ.
    #
    # The input must contain all elements before position.
    #
    # @param cnpj [String] The CNPJ for which the checksum digit is calculated.
    # @param position [Integer] The position of the checksum digit to be calculated.
    # @return [Integer] The calculated checksum digit.
    #
    # @example
    #   hashdigit("12345678901234", 13)   #=> 3
    #   hashdigit("98765432100100", 14)   #=> 9
    #
    # @private
    def self.hashdigit(cnpj, position)
      # Generate weights: from (position - 8) down to 2, then from 9 down to 2
      weights = []
      (position - 8).downto(2) { |w| weights << w }
      9.downto(2) { |w| weights << w }

      val = cnpj.chars.first(position - 1).zip(weights).sum do |digit, weight|
        digit.to_i * weight
      end % 11

      val < 2 ? 0 : 11 - val
    end

    # Calculates the verifying checksum digits for a given CNPJ base number.
    #
    # This function computes the verifying checksum digits for a provided CNPJ
    # base number. The basenum should be a digit-string of the appropriate length.
    #
    # @param basenum [String] The base number of the CNPJ for which verifying
    #   checksum digits are calculated.
    # @return [String] The verifying checksum digits.
    #
    # @example
    #   checksum("123456789012")   #=> "30"
    #   checksum("987654321001")   #=> "41"
    #
    # @private
    def self.checksum(basenum)
      first_digit = hashdigit(basenum, 13).to_s
      second_digit = hashdigit(basenum + first_digit, 14).to_s
      first_digit + second_digit
    end

    private_class_method :hashdigit, :checksum

    # Removes CNPJ formatting and returns the normalized value, capped to 14
    # characters.
    #
    # @param value [String, Integer] A CNPJ, with or without formatting.
    # @param options [Hash] `:version` `1` (default) keeps digits only; `2`
    #   keeps letters and digits, upper-cased (the alphanumeric CNPJ format).
    # @return [String] The parsed value.
    #
    # @example
    #   parse("46.843.485/0001-86")  #=> "46843485000186"
    def self.parse(value, options = {})
      sanitize(value, options)[0, 14]
    end

    # Every digit of the value, or every letter and digit with `version: 2`.
    #
    # @private
    def self.sanitize(value, options)
      return Internal.digits(value) unless Internal.option(options, :version) == 2

      Internal.code?(value) ? value.to_s.gsub(/[^a-zA-Z0-9]/, '').upcase : ''
    end
    private_class_method :sanitize

    # Reads the fields of a CNPJ, masked (spaces, dots, hyphens and slashes
    # between the groups) or not.
    #
    # @param value [String]
    # @param options [Hash] `version:` (Integer) `1` (default) reads numeric
    #   CNPJs only, `2` also reads alphanumeric ones.
    # @return [Hash, nil] `{ root:, branch:, checkDigits:, isInitialHeadquarters: }`,
    #   nil if the CNPJ is invalid. `isInitialHeadquarters` is true when the
    #   branch is `0001`, the headquarters when the CNPJ was created.
    #
    # @example
    #   get_info('12.345.678/0001-95')
    #   #=> { root: '12345678', branch: '0001', checkDigits: '95', isInitialHeadquarters: true }
    def self.get_info(value, options = {})
      return nil unless value.is_a?(String)

      raw = value.strip.upcase
      return nil unless raw.match?(%r{\A[0-9A-Z]{2}[\s.\-/]*[0-9A-Z]{3}[\s.\-/]*[0-9A-Z]{3}[\s.\-/]*[0-9A-Z]{4}[\s.\-/]*\d{2}\z})

      cnpj = raw.gsub(%r{[\s.\-/]}, '')
      alphanumeric = cnpj.match?(/[A-Z]/)
      return nil if alphanumeric && Internal.option(options, :version) != 2
      return nil unless valid?(cnpj, version: alphanumeric ? 2 : 1)

      {
        root: cnpj[0, 8],
        branch: cnpj[8, 4],
        checkDigits: cnpj[12, 2],
        isInitialHeadquarters: cnpj[8, 4] == '0001'
      }
    end

    class << self
      alias is_valid valid?
    end
  end
end
