require_relative 'area-code-utils'
require_relative 'internal'

module BrazilianUtils
  # Utilities for formatting, validating, and generating Brazilian phone numbers.
  #
  # Brazilian phone numbers come in two types:
  # - Mobile (Celular): 11 digits - DDD (2 digits) + [7-9] + 8 digits, e.g., "11994029275"
  # - Landline (Fixo): 10 digits - DDD (2 digits) + [2-6] + 7 digits, e.g., "1635014415"
  #
  # DDD (Discagem Direta à Distância) is the area code, one of the 67 in use.
  module PhoneUtils
    # Pattern for mobile phone numbers (11 digits: DDD + [7-9] + 8 digits)
    MOBILE_PATTERN = /\A\d{2}[7-9]\d{8}\z/.freeze

    # Pattern for landline phone numbers (10 digits: DDD + [2-6] + 7 digits)
    LANDLINE_PATTERN = /\A\d{2}[2-6]\d{7}\z/.freeze

    # The numbers after the DDD kept for the satellite phones.
    SATELLITE_PREFIX = '700'
    private_constant :SATELLITE_PREFIX

    # What a phone number is written with.
    PHONE_CHARACTERS = %r{\A[\d[:space:]()+./-]*\z}.freeze
    private_constant :PHONE_CHARACTERS

    # Pattern for international dialing code (+55 or 55)
    INTERNATIONAL_CODE_PATTERN = /\+?55/.freeze

    # Códigos Não Geográficos (Anatel) that take 7 digits.
    SERVICE_CNG_PREFIXES = %w[0300 0303 0500 0800 0900].freeze

    # 3-digit public-utility numbers designated by Anatel, one by one.
    # @see https://www.gov.br/anatel/pt-br/regulado/numeracao/codigos-nacionais/servicos-de-utilidade-publica-e-de-emergencia
    SERVICE_SHORT_CODES = %w[
      100 102 103 104 105 106 111 112 115 116 117 118 121 123 125
      127 128 129 130 132 133 134 135 136 138 141 142 145 146 147
      148 150 151 152 153 154 155 156 157 158 159 160 161 162 163
      164 165 166 167 168 174 180 181 185 188 190 191 192 193 194
      195 196 197 198 199
    ].freeze

    PHONE_TYPES = %w[mobile landline service].freeze
    private_constant :PHONE_TYPES

    # Masks of {format_phone}: `0` is a digit, `*` a hidden one.
    PHONE_MASKS = {
      sn: '00000-0000',
      landline: '(00) 0000-0000', mobile: '(00) 00000-0000',
      international_landline: '00 0000-0000', international_mobile: '00 00000-0000',
      e164_landline: '0000000000', e164_mobile: '00000000000',
      abbreviated: '0000-0000', non_geographic: '0000 000 0000'
    }.freeze

    OBFUSCATED_PHONE_MASKS = {
      sn: '*****-**00',
      landline: '(00) ****-**00', mobile: '(00) *****-**00',
      international_landline: '00 ****-**00', international_mobile: '00 *****-**00',
      e164_landline: '00******00', e164_mobile: '00*******00',
      abbreviated: '0000-**00', non_geographic: '0000 *** **00'
    }.freeze
    private_constant :PHONE_MASKS, :OBFUSCATED_PHONE_MASKS

    # Removes a leading country code (`+55`, `0055` or a bare `55`) from an
    # already digits-only string, but only when doing so leaves 10 or 11
    # digits (so a DDD of `55`, e.g. Rio Grande do Sul, is not mistaken for
    # the country code).
    #
    # @param digits [String] A digits-only phone number.
    # @return [String] The digits, with the country code removed if applicable.
    #
    # @private
    def self.strip_country_code(digits)
      %w[0055 55].each do |prefix|
        return digits[prefix.length..-1] if digits.start_with?(prefix) && [10, 11].include?(digits.length - prefix.length)
      end
      digits
    end

    private_class_method :strip_country_code

    # Removes phone formatting and keeps only digits, capped to 11 digits.
    #
    # A country code (`+55`, `0055` or a bare `55`) is stripped only when 10
    # or 11 digits are left, so an area code of `55` is not mistaken for it.
    #
    # @param value [String, Integer] The value to parse.
    # @return [String] The parsed digits.
    #
    # @example
    #   parse("(11) 98888-7777")     #=> "11988887777"
    #   parse("+55 11 98888-7777")   #=> "11988887777"
    #   parse("55988887777")         #=> "55988887777" (55 read as DDD)
    def self.parse(value)
      Internal.code?(value) ? national_digits(value)[0, 11] : ''
    end

    # Formats a Brazilian phone number, complete or not, as far as the digits go.
    #
    # Without `options`, formats as the subscriber number only (`sn` mask,
    # no DDD): e.g. `"988887777"` becomes `"98888-7777"`. Other masks:
    # `:nanp` or `:ddd` (`(11) 99402-9275`), `:e164` (`+5511994029275`),
    # `:international` (`+55 11 99402-9275`), `:service`
    # (`0800 123 4567`) and `:auto`, which picks the mask that suits the number.
    # An unknown mask is read as `:sn`.
    #
    # @param phone [String, Integer] A phone number, with or without formatting.
    # @param options [Hash] `:mask` picks the mask (default `:sn`).
    #   `:obfuscate` (default false) hides the subscriber number but its last
    #   2 digits.
    #
    # @return [String] The formatted phone number, or an empty string when
    #   there is nothing to format.
    #
    # @example
    #   format_phone("988887777")     #=> "98888-7777"
    #   format_phone("11994029275", mask: :nanp) #=> "(11) 99402-9275"
    #   format_phone("119", mask: :nanp) #=> "(11) 9"
    #   format_phone("08001234567", mask: :auto) #=> "0800 123 4567"
    #   format_phone("11994029275", mask: :auto, obfuscate: true) #=> "(11) *****-**75"
    def self.format_phone(phone, options = {})
      return '' unless Internal.code?(phone)

      obfuscate = Internal.option(options, :obfuscate)
      masks = obfuscate ? OBFUSCATED_PHONE_MASKS : PHONE_MASKS
      service = service_digits(phone)
      national = national_digits(phone)
      mask = Internal.option(options, :mask).to_s
      mask = auto_mask(phone, service, national) if mask == 'auto'

      if mask == 'service' || (%w[e164 international].include?(mask) && service_number_matches?(service))
        return format_service(service, masks, obfuscate)
      end

      case mask
      when 'e164', 'international'
        return '' if national.empty?

        line = national.length > 10 ? :mobile : :landline
        "+55#{' ' if mask == 'international'}#{Internal.mask(national, masks[:"#{mask}_#{line}"])}"
      when 'nanp', 'ddd'
        typed = strip_explicit_country_code(phone)
        Internal.mask(typed, masks[typed.length == 10 ? :landline : :mobile])
      else
        Internal.mask(strip_explicit_country_code(phone), masks[:sn])
      end
    end

    # Alias for format_phone
    class << self
      alias format format_phone
    end

    # Returns if a Brazilian phone number is valid (mobile or landline).
    #
    # A country code (`+55`, `0055` or a bare `55`) is accepted and removed
    # first, as in {parse}.
    #
    # @param phone_number [String] The phone number to validate.
    # @param type [Symbol, String, Hash, nil] :mobile, :landline, "mobile",
    #   "landline", or a Hash of options (`:type`, `:mobile_version`, or
    #   `:accept`, the list of the types to accept among "mobile", "landline"
    #   and "service", and `:version`, the same as `:mobile_version`).
    #   If not specified, checks for either type.
    #
    # @return [Boolean] True if the phone number is valid, false otherwise
    #
    # @example
    #   is_valid("11994029275")   #=> true (mobile)
    #   is_valid("1635014415")    #=> true (landline)
    #   is_valid("+5511994029275") #=> true (country code stripped first)
    def self.is_valid(phone_number, type = nil)
      options = type.is_a?(Hash) ? type : { type: type }
      accept = Internal.option(options, :accept)
      unless accept.is_a?(Array)
        requested = Internal.option(options, :type).to_s
        accept = PHONE_TYPES.include?(requested) ? [requested] : %w[mobile landline]
      end
      accept = accept.map(&:to_s)
      version = Internal.option(options, :mobile_version) || Internal.option(options, :version)

      (accept.include?('service') && Internal.code?(phone_number) && is_valid_service(phone_number.to_s)) ||
        (accept.include?('landline') && is_valid_landline(phone_number)) ||
        (accept.include?('mobile') && is_valid_mobile(phone_number, version: version))
    end

    # Alias for is_valid
    class << self
      alias valid? is_valid
    end

    # Validates if a phone number is a valid Brazilian mobile phone (DDD in use +
    # 9 digits, the first one 7, 8 or 9). Spaces, parentheses, dots, hyphens and
    # slashes are accepted, and a country code is removed first, as in {parse}.
    #
    # @param value [String] The phone number to validate.
    # @param options [Hash] `:version` 1 (default) or 2, which refuses the 700
    #   series, of the satellite phones (Resolução Anatel nº 749/2022).
    # @return [Boolean]
    def self.is_valid_mobile(value, options = {})
      return false unless written_phone?(value)

      digits = national_digits(value)
      return false unless MOBILE_PATTERN.match?(digits) && area_code?(digits)

      [nil, 0, 1].include?(Internal.option(options, :version)) || digits[2, 3] != SATELLITE_PREFIX
    end

    class << self
      alias valid_mobile? is_valid_mobile
    end

    # Validates if a phone number is a valid Brazilian landline phone (DDD in use +
    # 8 digits, the first one from 2 to 6). A country code is accepted and
    # removed first, as in {parse}.
    #
    # @param value [String]
    # @return [Boolean]
    def self.is_valid_landline(value)
      return false unless written_phone?(value)

      digits = national_digits(value)
      LANDLINE_PATTERN.match?(digits) && area_code?(digits)
    end

    class << self
      alias valid_landline? is_valid_landline
    end

    # Validates if a phone number is a valid Brazilian service number
    # (Código Não Geográfico or a 3-digit public-utility code). A country
    # code is accepted and removed first.
    #
    # @param value [String]
    # @return [Boolean]
    def self.is_valid_service(value)
      written_phone?(value) && service_number_matches?(service_digits(value))
    end

    class << self
      alias valid_service? is_valid_service
    end

    # Removes common symbols from a Brazilian phone number string.
    #
    # Removes: (, ), -, +, and spaces
    #
    # @param phone_number [String] The phone number to remove symbols from
    #
    # @return [String] A new string with the specified symbols removed
    #
    # @example
    #   remove_symbols_phone("(11)99402-9275")
    #   #=> "11994029275"
    #
    #   remove_symbols_phone("+55 11 99402-9275")
    #   #=> "5511994029275"
    #
    #   remove_symbols_phone("(16) 3501-4415")
    #   #=> "1635014415"
    def self.remove_symbols_phone(phone_number)
      return '' unless phone_number.is_a?(String)

      phone_number.gsub(/[\(\)\-\+\s]/, '')
    end

    # Alias for remove_symbols_phone
    class << self
      alias remove_symbols remove_symbols_phone
      alias sieve remove_symbols_phone
    end

    # Generates a valid and random phone number.
    #
    # @param type [Symbol, String, nil] :mobile, :landline, :service, or the
    #   same as a String. If not specified, generates a mobile or a landline
    #   number randomly.
    #
    # @return [String] A randomly generated valid phone number
    #
    # @example
    #   generate
    #   #=> "2234451215" (random type)
    #
    #   generate(:mobile)
    #   #=> "11999115895"
    #
    #   generate(:landline)
    #   #=> "1635317900"
    #
    #   generate("mobile")
    #   #=> "21987654321"
    def self.generate(type = nil)
      type_str = type.to_s if type

      case type_str
      when 'mobile'
        generate_mobile_phone
      when 'landline'
        generate_landline_phone
      when 'service'
        generate_service_phone
      else
        [method(:generate_mobile_phone), method(:generate_landline_phone)].sample.call
      end
    end

    # Removes the international dialing code (+55 or 55) from a phone number.
    #
    # Only removes the code if the resulting number has more than 11 digits.
    #
    # @param phone_number [String] The phone number with or without international code
    #
    # @return [String] The phone number without international code, or the same number if no code present
    #
    # @example
    #   remove_international_dialing_code("5511994029275")
    #   #=> "11994029275"
    #
    #   remove_international_dialing_code("+5511994029275")
    #   #=> "11994029275"
    #
    #   remove_international_dialing_code("1635014415")
    #   #=> "1635014415" (no international code)
    #
    #   remove_international_dialing_code("+55 11 99402-9275")
    #   #=> "+55 11 99402-9275" (has spaces, length check fails)
    def self.remove_international_dialing_code(phone_number)
      return '' unless phone_number.is_a?(String)

      # Only touch a "clean" digit string (with an optional leading '+') that
      # is longer than 11 digits; anything with spaces/hyphens/etc. is left
      # alone rather than partially stripped.
      digits_part = phone_number.sub(/\A\+/, '')

      if INTERNATIONAL_CODE_PATTERN.match?(phone_number) &&
         digits_part.match?(/\A\d+\z/) && digits_part.length > 11
        # Anchor to the start so only the leading "+55"/"55" is stripped
        # (a plain #sub would also drop the '+' and could hit an unrelated
        # "55" further into the number, e.g. an RS-state "55" DDD).
        phone_number.sub(/\A\+?55/, '')
      else
        phone_number
      end
    end

    # @private
    def self.written_phone?(value)
      value.is_a?(String) && PHONE_CHARACTERS.match?(value)
    end

    private_class_method :written_phone?

    # @private
    def self.area_code?(digits)
      !AreaCodeUtils.get_info(digits[0, 2]).nil?
    end

    private_class_method :area_code?

    # Returns if a value is a valid Brazilian service number.
    #
    # @param value [String] Digits-only phone number.
    # @return [Boolean]
    #
    # @private
    def self.service_number_matches?(value)
      case value.length
      when 11 then SERVICE_CNG_PREFIXES.include?(value[0, 4])
      when 8 then value.start_with?('300', '400')
      else SERVICE_SHORT_CODES.include?(value)
      end
    end

    private_class_method :service_number_matches?

    # Generates a valid DDD (area code) number.
    #
    # It is one of the DDDs in use.
    #
    # @return [String] A 2-digit DDD number
    #
    # @private
    def self.generate_ddd_number
      (11..99).to_a.shuffle.find { |ddd| AreaCodeUtils.get_info(ddd) }.to_s
    end

    private_class_method :generate_ddd_number

    # Generates a valid and random mobile phone number.
    #
    # Format: DDD + 9 + 8 random digits (total 11 digits)
    #
    # @return [String] A valid mobile phone number
    #
    # @private
    def self.generate_mobile_phone
      ddd = generate_ddd_number
      client_number = 8.times.map { rand(0..9) }.join

      "#{ddd}9#{client_number}"
    end

    private_class_method :generate_mobile_phone

    # Generates a valid and random landline phone number.
    #
    # Format: DDD + [2-5] + 7 random digits (total 10 digits)
    #
    # @return [String] A valid landline phone number
    #
    # @private
    def self.generate_landline_phone
      ddd = generate_ddd_number
      first_digit = rand(2..5)
      remaining_digits = rand(0..9999999).to_s.rjust(7, '0')

      "#{ddd}#{first_digit}#{remaining_digits}"
    end

    private_class_method :generate_landline_phone

    # @return [String] A Código Não Geográfico or a 300X/400X number
    #
    # @private
    def self.generate_service_phone
      prefix, rest = [[SERVICE_CNG_PREFIXES.sample, 7], [%w[300 400].sample, 5]].sample
      prefix + Array.new(rest) { rand(10) }.join
    end

    # Digits after an explicit country code (`+55` or `0055`), however many
    # are left; all the digits when there is none.
    #
    # @private
    def self.strip_explicit_country_code(value)
      value.to_s.sub(/\A[[:space:]]*(?:\+|00)[[:space:]]*55/, '').gsub(/\D/, '')
    end

    # Digits of the national number, without the country code.
    #
    # @private
    def self.national_digits(value)
      digits = value.to_s.gsub(/\D/, '')
      stripped = strip_explicit_country_code(value)
      stripped == digits ? strip_country_code(digits) : stripped
    end

    # Digits of a service number, without the country code.
    #
    # @private
    def self.service_digits(value)
      digits = national_digits(value)
      service_number_matches?(digits) ? digits : strip_explicit_country_code(value)
    end

    # @private
    def self.auto_mask(phone, service, national)
      digits = Internal.digits(phone)
      return 'service' if service_number_matches?(service)
      return 'international' if national != digits

      digits.length > 9 ? 'nanp' : 'sn'
    end

    # @private
    def self.format_service(digits, masks, obfuscate)
      return Internal.mask(digits, masks[:non_geographic]) if digits.start_with?(*SERVICE_CNG_PREFIXES)
      return Internal.mask(digits, masks[:abbreviated]) if digits.start_with?('300', '400')

      obfuscate && !service_number_matches?(digits) ? '*' * digits.length : digits
    end

    private_class_method :generate_service_phone, :strip_explicit_country_code, :national_digits, :service_digits,
                         :auto_mask, :format_service
  end
end
