require_relative 'internal'

module BrazilianUtils
  # Utilities for formatting, validating, and generating Brazilian Legal Process IDs.
  #
  # A legal process ID (Número de Processo Judicial) is a 20-digit code that identifies
  # a legal case in the Brazilian judiciary system. The format is:
  # NNNNNNN-DD.AAAA.J.TR.OOOO
  #
  # Where:
  # - NNNNNNN: Sequential number (7 digits)
  # - DD: Verification digits (2 digits) - checksum
  # - AAAA: Year the process was filed (4 digits)
  # - J: Judicial segment (1 digit) - Orgão
  # - TR: Court (2 digits) - Tribunal
  # - OOOO: Court of origin (4 digits) - Foro
  #
  # This module does not verify if a legal process ID corresponds to a real case;
  # it only validates the format and structure of the ID.
  module LegalProcessUtils
    # Segments of the Judiciary by the `J` digit of the CNJ number.
    SEGMENTS = {
      '1' => 'supreme-federal-court',
      '2' => 'national-council-of-justice',
      '3' => 'superior-court-of-justice',
      '4' => 'federal',
      '5' => 'labor',
      '6' => 'electoral',
      '7' => 'military',
      '8' => 'state',
      '9' => 'state-military'
    }.freeze

    # Tribunals (`TR`) of each segment, from Resolução CNJ 65/2008: `0` is the
    # superior court itself and `90` the federal and labor councils.
    TRIBUNALS = {
      '1' => [0],
      '2' => [0],
      '3' => [0],
      '4' => [*1..6, 90],
      '5' => [*0..24, 90],
      '6' => [*0..27],
      '7' => [*0..12],
      '8' => [*1..27],
      '9' => [13, 21, 26]
    }.freeze
    private_constant :SEGMENTS, :TRIBUNALS

    # Mask of the options form of the formatter.
    PATTERN = '0000000-00.0000.0.00.0000'
    FORMAT = /\A#{[7, 2, 4, 1, 2, 4].map { |size| "(\\d{#{size}})" }.join(Internal::SEPARATORS)}\z/.freeze
    private_constant :PATTERN, :FORMAT

    # Removes specific symbols (dots and hyphens) from a legal process ID.
    #
    # This function takes a legal process ID as input and removes all occurrences
    # of the '.' and '-' characters from it.
    #
    # @param legal_process [String] A legal process ID containing symbols to be removed
    #
    # @return [String] The legal process ID string with the specified symbols removed
    #
    # @example
    #   remove_symbols("123.45-678.901.234-56.7890")
    #   #=> "12345678901234567890"
    #
    #   remove_symbols("9876543-21.0987.6.54.3210")
    #   #=> "98765432109876543210"
    #
    #   remove_symbols("1234567890123456789012345")
    #   #=> "1234567890123456789012345"
    def self.remove_symbols(legal_process)
      return '' unless legal_process.is_a?(String)
      
      legal_process.gsub('.', '').gsub('-', '')
    end

    # Formats a legal process ID into the standard format.
    #
    # The mask NNNNNNN-DD.AAAA.J.TR.OOOO is applied as far as the digits go and
    # the check digits are not verified: use {is_valid} for that.
    #
    # @param legal_process_id [String, Integer] The legal process ID, with or without formatting
    #
    # @param options [Hash] `:pad` left-pads the digits with zeros to the full
    #   length first.
    # @return [String] An empty string when there is no digit to format.
    #
    # @example
    #   format_legal_process("12345678901234567890")
    #   #=> "1234567-89.0123.4.56.7890"
    #
    #   format_legal_process("98765432109876543210")
    #   #=> "9876543-21.0987.6.54.3210"
    #
    #   format_legal_process("12345678")
    #   #=> "1234567-8"
    def self.format_legal_process(legal_process_id, options = {})
      Internal.mask(Internal.digits(legal_process_id), PATTERN, Internal.option(options, :pad))
    end

    # Checks if a legal process ID is valid.
    #
    # This function validates:
    # 1. The format (20 digits)
    # 2. The checksum (DD verification digits)
    # 3. The segment (J) and tribunal (TR), against Resolução CNJ 65/2008. The
    #    unit of origin (OOOO) is not checked: each tribunal codifies its own
    #
    # This function does not verify if the legal process ID corresponds to a real case;
    # it only validates the format and structure of the ID.
    #
    # @param legal_process_id [String] A digit-only or formatted string representing 
    #   the legal process ID
    #
    # @return [Boolean] Returns true if the legal process ID is valid, false otherwise
    #
    # @example
    #   is_valid("00020802520125150049")
    #   #=> true
    #
    #   is_valid("0002080-25.2012.5.15.0049")
    #   #=> true
    #
    #   is_valid("123")
    #   #=> false
    def self.is_valid(legal_process_id)
      !get_info(legal_process_id).nil?
    end

    # Alias for is_valid to provide Ruby-style naming
    class << self
      alias valid? is_valid
    end

    # Generates a random legal process ID.
    #
    # @param year [Integer, Hash] The year for the legal process ID (default
    #   is current year), or a single options Hash (as the contract's
    #   `GenerateProcessoJuridicoParams`) with `:year` and `:court`.
    #   The year should not be in the past.
    # @param orgao [Integer] The judicial segment code (1-9) for the legal process ID
    #   (default is random). Ignored when `year` is a Hash.
    #
    # @return [String, nil] A randomly generated legal process ID (20 digits),
    #   or nil if arguments are invalid
    #
    # @example
    #   generate(2023, 5)
    #   #=> "51659517020235080562" (example, actual value is random)
    #
    #   generate()
    #   #=> "88031888120233030000" (uses current year and random orgao)
    #
    #   generate(year: 2023, court: 5)
    #   #=> "51659517020235080562" (contract-style options Hash)
    #
    #   generate(2022, 10)
    #   #=> nil (year in the past, orgao out of range)
    def self.generate(year = Time.now.year, orgao = nil)
      if year.is_a?(Hash)
        options = year
        year = options[:year] || options['year'] || Time.now.year
        orgao = options[:court] || options[:orgao] || options['court'] || options['orgao']
      end
      orgao ||= rand(1..9)
      return nil unless year.is_a?(Integer) && year.between?(Time.now.year, 9999)

      tribunals = TRIBUNALS[orgao.to_s]
      return nil unless orgao.is_a?(Integer) && tribunals

      sequential = Kernel.format('%07d', rand(10**7))
      tail = Kernel.format('%d%d%02d%04d', year, orgao, tribunals.sample, rand(10**4))
      "#{sequential}#{checksum("#{sequential}#{tail}".to_i)}#{tail}"
    end

    # Calculates the checksum (verification digits) for a legal process ID.
    #
    # The checksum is calculated as: 98 - ((basenum * 100) % 97), padded to 2 digits.
    # This is the ISO 7064 MOD 97-10 check digit used by CNJ Resolution 65/2008,
    # art. 1º, § 2º.
    #
    # @param basenum [Integer] The base number for checksum calculation
    #   (without the verification digits)
    #
    # @return [String] The checksum value as a 2-digit string
    #
    # @private
    def self.checksum(basenum)
      result = 98 - ((basenum * 100) % 97)
      result.to_s.rjust(2, '0')
    end

    private_class_method :checksum

    # Removes legal process formatting and keeps only digits, capped to 20
    # digits.
    #
    # @param value [String, Integer] A legal process number, with or without
    #   the CNJ mask.
    # @return [String] The parsed digits.
    #
    # @example
    #   parse("0002080-25.2012.5.15.0049")  #=> "00020802520125150049"
    #   parse("00020802520125150049123")    #=> "00020802520125150049"
    def self.parse(value)
      Internal.digits(value)[0, 20]
    end

    # Reads the fields of a legal process number, masked (spaces, dots,
    # hyphens and slashes between the groups) or not. The unit of origin is
    # not checked: each tribunal codifies its own.
    #
    # @param value [String]
    # @return [Hash, nil] `{ sequentialNumber:, checkDigits:, year:, segment:,
    #   segmentCode:, tribunalCode:, originUnit: }`, nil if the number is
    #   invalid.
    #
    # @example
    #   get_info('0002080-25.2012.5.15.0049')
    #   #=> { sequentialNumber: '0002080', checkDigits: '25', year: 2012, segment: 'labor',
    #   #     segmentCode: '5', tribunalCode: '15', originUnit: '0049' }
    def self.get_info(value)
      return nil unless value.is_a?(String)

      match = FORMAT.match(Internal.trim(value))
      return nil unless match

      sequential, check_digits, year, segment, tribunal, origin = match.captures
      return nil unless checksum("#{sequential}#{year}#{segment}#{tribunal}#{origin}".to_i) == check_digits
      return nil unless TRIBUNALS.fetch(segment, []).include?(tribunal.to_i)

      {
        sequentialNumber: sequential,
        checkDigits: check_digits,
        year: year.to_i,
        segment: SEGMENTS[segment].dup,
        segmentCode: segment,
        tribunalCode: tribunal,
        originUnit: origin
      }
    end
  end
end
