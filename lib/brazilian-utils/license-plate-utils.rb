require_relative 'internal'

module BrazilianUtils
  # Utilities for formatting, validating, and generating Brazilian license plates.
  #
  # Brazilian license plates come in two formats:
  # - Old format: LLLNNNN (3 letters + 4 numbers) e.g., "ABC-1234"
  # - Mercosul format: LLLNLNN (3 letters + 1 number + 1 letter + 2 numbers) e.g., "ABC1D23"
  #
  # The Mercosul format was introduced in 2018 as part of a standardization
  # effort across Mercosul countries.
  module LicensePlateUtils
    # Pattern for old format license plates (LLLNNNN)
    OLD_FORMAT_PATTERN = /\A[A-Z]{3}[0-9]{4}\z/.freeze
    
    # Pattern for Mercosul format license plates (LLLNLNN)
    MERCOSUL_PATTERN = /\A[A-Z]{3}\d[A-Z]\d{2}\z/.freeze

    # A plate with separators only between the letters and the rest.
    MASKED_PATTERN = /\A[[:space:]]*[A-Za-z]{3}#{Internal::SEPARATORS}[0-9A-Za-z]{4}[[:space:]]*\z/.freeze
    private_constant :MASKED_PATTERN

    # The 5th character of the plates made as Mercosul: A to J are the plates
    # converted from the old pattern.
    MERCOSUL_LETTERS = ('K'..'Z').to_a.freeze
    private_constant :MERCOSUL_LETTERS

    # Converts an old pattern license plate (LLLNNNN) to Mercosul format (LLLNLNN).
    #
    # The conversion replaces the first digit (position 4) with its corresponding letter
    # (0→A, 1→B, 2→C, ..., 9→J).
    #
    # @param license_plate [String] A string representing the old pattern license plate
    #
    # @return [String] The converted Mercosul license plate (LLLNLNN), empty if invalid
    #
    # @example
    #   convert_to_mercosul("ABC1234")
    #   #=> "ABC1C34"
    #
    #   convert_to_mercosul("ABC4567")
    #   #=> "ABC4F67"
    #
    #   convert_to_mercosul("ABC-1234")
    #   #=> "ABC1C34"
    #
    #   convert_to_mercosul("ABC4*67")
    #   #=> ""
    def self.convert_to_mercosul(license_plate)
      return '' unless get_format(license_plate) == 'LLLNNNN'

      # Convert the 5th character (index 4): 0→A, 1→B, 2→C, etc.
      plate = parse(license_plate)
      plate[4] = ('A'.ord + plate[4].to_i).chr
      plate
    end

    # Formats a license plate into the correct pattern, as far as it goes:
    # - Old format: adds dash (ABC-1234)
    # - Mercosul format: uppercase without dash (ABC1D34)
    #
    # @param license_plate [String] A license plate string
    #
    # @return [String] The formatted license plate, or an empty string for what
    #   cannot be the start of a plate
    #
    # @example
    #   format_license_plate("ABC1234")
    #   #=> "ABC-1234" (old format with dash)
    #
    #   format_license_plate("abc1e34")
    #   #=> "ABC1E34" (Mercosul format, uppercase)
    #
    #   format_license_plate("ABC12")
    #   #=> "ABC-12" (incomplete)
    #
    #   format_license_plate("1234ABC")
    #   #=> ""
    def self.format_license_plate(license_plate)
      plate = parse(license_plate)
      letters = plate[0, 3]
      rest = plate[3..-1].to_s
      return '' unless letters.match?(/\A[A-Z]{1,3}\z/)
      return "#{letters}-#{rest}" if rest.match?(/\A\d{1,4}\z/)

      rest.empty? || rest.match?(/\A\d[A-Z]\d{0,2}\z/) ? plate : ''
    end

    # Alias for format_license_plate
    class << self
      alias format format_license_plate
    end

    # Returns if a Brazilian license plate number is valid.
    #
    # It does not verify if the plate actually exists, only validates the format.
    #
    # @param license_plate [String] The license plate number to be validated
    # @param type [Symbol, String, nil] :old_format, :mercosul, "old_format", or "mercosul".
    #   If not specified, checks for either format.
    #   A Hash with `format:` ("LLLNNNN" or "LLLNLNN") is also accepted.
    #
    # @return [Boolean] True if the plate number is valid, false otherwise
    #
    # @example
    #   is_valid("ABC1234")
    #   #=> true (old format)
    #
    #   is_valid("ABC1D34")
    #   #=> true (Mercosul format)
    #
    #   is_valid("ABC-1234")
    #   #=> true (old format with dash)
    #
    #   is_valid("ABC1234", :old_format)
    #   #=> true
    #
    #   is_valid("ABC1D34", :old_format)
    #   #=> false
    #
    #   is_valid("ABC1D34", :mercosul)
    #   #=> true
    #
    #   is_valid("ABCD123")
    #   #=> false
    def self.is_valid(license_plate, type = nil)
      return false unless license_plate.is_a?(String) && MASKED_PATTERN.match?(license_plate)

      plate = parse(license_plate)

      if type.is_a?(Hash)
        format = Internal.option(type, :format)
        type = format if %w[LLLNNNN LLLNLNN].include?(format)
      end

      case type.to_s
      when 'old_format', 'LLLNNNN'
        OLD_FORMAT_PATTERN.match?(plate)
      when 'mercosul', 'LLLNLNN'
        MERCOSUL_PATTERN.match?(plate)
      else
        OLD_FORMAT_PATTERN.match?(plate) || MERCOSUL_PATTERN.match?(plate)
      end
    end

    # Alias for is_valid
    class << self
      alias valid? is_valid
    end

    # Removes the dash (-) symbol from a license plate string.
    #
    # @param license_plate_number [String] A license plate number containing symbols
    #
    # @return [String] The license plate number with dashes removed
    #
    # @example
    #   remove_symbols("ABC-1234")
    #   #=> "ABC1234"
    #
    #   remove_symbols("abc123")
    #   #=> "abc123"
    #
    #   remove_symbols("ABCD123")
    #   #=> "ABCD123"
    def self.remove_symbols(license_plate_number)
      return '' unless license_plate_number.is_a?(String)
      
      license_plate_number.gsub('-', '')
    end

    # Returns the format of a license plate.
    #
    # Returns 'LLLNNNN' for the old pattern and 'LLLNLNN' for the Mercosul one.
    #
    # @param license_plate [String] A license plate string without symbols
    #
    # @return [String, nil] The format of the license plate (LLLNNNN, LLLNLNN) or nil if invalid
    #
    # @example
    #   get_format("ABC1234")
    #   #=> "LLLNNNN"
    #
    #   get_format("abc1d23")
    #   #=> "LLLNLNN"
    #
    #   get_format("ABC-1234")
    #   #=> "LLLNNNN" (dash is removed automatically)
    #
    #   get_format("ABCD123")
    #   #=> nil
    def self.get_format(license_plate)
      return nil unless is_valid(license_plate)

      OLD_FORMAT_PATTERN.match?(parse(license_plate)) ? 'LLLNNNN' : 'LLLNLNN'
    end

    # Generates a valid license plate in the given format.
    #
    # @param format [String] 'LLLNNNN' for the old pattern. Anything else gives
    #   the default, 'LLLNLNN', the Mercosul one, whose 5th character goes from K
    #   to Z: A to J are the plates converted from the old pattern.
    #
    # @return [String] A randomly generated license plate number
    #
    # @example
    #   generate
    #   #=> "ABC1M23" (Mercosul format by default)
    #
    #   generate('LLLNNNN')
    #   #=> "ABC1234" (old format)
    def self.generate(format = 'LLLNLNN')
      letters = Array.new(3) { ('A'..'Z').to_a.sample }.join
      digits = Array.new(4) { rand(10).to_s }
      digits[1] = MERCOSUL_LETTERS.sample unless format == 'LLLNNNN'
      letters + digits.join
    end

    # Removes separators from a license plate, upper-cases it and caps it to
    # 7 characters.
    #
    # @param value [String] A license plate string, in any case, with or
    #   without separators.
    # @return [String] The parsed value.
    #
    # @example
    #   parse("abc-1234")     #=> "ABC1234"
    #   parse("abc123456")    #=> "ABC1234"
    def self.parse(value)
      return '' unless value.is_a?(String)

      value.gsub(/[^0-9A-Za-z]/, '').upcase[0, 7]
    end
  end
end
