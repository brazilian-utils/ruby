require_relative 'state-utils'

module BrazilianUtils
  # Utilities for the 44-position DF-e (Documento Fiscal eletrônico) access
  # key shared by NF-e, NFC-e, CT-e, MDF-e, CT-e OS, GTV-e, BP-e, NF3e and
  # NFCom.
  #
  # The key is numeric but for the tax ID, which has letters when the CNPJ of
  # the issuer is alphanumeric (from July 2026 on).
  module NfeKeyUtils
    LENGTH = 44

    ID_PREFIXES = %w[NFCom NF3e NFe CTe MDFe BPe].freeze

    VALID_MODELS = %w[55 65 57 58 67 64 63 66 62].freeze

    # NFCom and NF3e: the first digit of the code is the authorization site.
    AUTHORIZATION_SITE_MODELS = %w[62 66].freeze

    # Positions of the key that may have a letter (the first 12 of the CNPJ).
    ALPHANUMERIC_POSITIONS = (6..17).freeze
    private_constant :AUTHORIZATION_SITE_MODELS, :ALPHANUMERIC_POSITIONS

    # @private
    def self.apply_mask(digits, group_size)
      digits.chars.each_slice(group_size).map(&:join).join(' ')
    end

    private_class_method :apply_mask

    # @private
    def self.strip_id_prefix(raw)
      prefix = ID_PREFIXES.find { |p| raw[0, p.length].casecmp?(p) }
      prefix ? raw[prefix.length..-1] : raw
    end

    private_class_method :strip_id_prefix

    # Keeps the digits, and the letters that fall in the tax ID.
    #
    # @private
    def self.sanitize(raw)
      raw.gsub(/[^0-9A-Za-z]/, '').upcase.each_char.with_object(+'') do |char, key|
        key << char if char.match?(/\d/) || ALPHANUMERIC_POSITIONS.cover?(key.length)
      end
    end

    private_class_method :sanitize

    # Removes the formatting of a DF-e access key and keeps only digits (and
    # the letters of an alphanumeric CNPJ), capped to 44 characters. The XML
    # `Id` prefixes are stripped first.
    #
    # @param value [String, Integer]
    # @return [String]
    def self.parse(value)
      return '' unless value.is_a?(String) || value.is_a?(Integer)

      raw = strip_id_prefix(value.to_s)
      sanitize(raw)[0, LENGTH]
    end

    # Formats a DF-e access key into groups of 4 digits separated by
    # spaces. Does not validate (use {is_valid}).
    #
    # @param value [String]
    # @param options [Hash] `:pad` left-pads with zeros to 44 digits first.
    # @return [String]
    def self.format(value, options = {})
      raw = value.is_a?(String) ? strip_id_prefix(value) : value.to_s
      digits = sanitize(raw)
      digits = digits.rjust(LENGTH, '0') if options[:pad] || options['pad']
      return '' if digits.empty?

      apply_mask(digits, 4)
    end

    # @private
    def self.normalize(value)
      return nil unless value.is_a?(String)

      raw = strip_id_prefix(value.strip)
      return nil if raw.empty?

      # The printed groups of 4 are required once the key has letters.
      return nil if raw.match?(/[A-Za-z]/) && !raw.match?(%r{\A\w{4}(?:[\s.\-/]*\w{4}){10}\z})

      key = raw.gsub(%r{[\s.\-/]}, '').upcase
      key.match?(/\A\d{6}[0-9A-Z]{12}\d{26}\z/) ? key : nil
    end

    private_class_method :normalize

    # Modulus 11; a letter is worth its ASCII code minus 48.
    #
    # @private
    def self.check_digit(base43)
      weights = []
      w = 2
      base43.length.times do
        weights << w
        w = w == 9 ? 2 : w + 1
      end
      weights.reverse!

      sum = base43.chars.each_with_index.sum { |d, i| (d.ord - 48) * weights[i] }
      r = sum % 11
      r < 2 ? 0 : 11 - r
    end

    private_class_method :check_digit

    # @private
    def self.cnf_ok?(cnf, nnf)
      return false if cnf.chars.uniq.length == 1
      return false if cnf.to_i == nnf.to_i

      digits = cnf.chars.map(&:to_i)
      ascending = digits.each_cons(2).all? { |a, b| b == (a + 1) % 10 }
      descending = digits.each_cons(2).all? { |a, b| b == (a - 1) % 10 }

      !(ascending || descending)
    end

    private_class_method :cnf_ok?

    # Validates a 44-digit DF-e access key.
    #
    # @param value [String]
    # @return [Boolean]
    def self.is_valid(value)
      digits = normalize(value)
      return false unless digits

      cuf = digits[0, 2]
      model = digits[20, 2]
      nnf = digits[25, 9]
      tpemis = digits[34, 1]
      cnf = digits[35, 8]
      cdv = digits[43, 1]

      return false unless StateUtils.get_by_ibge_code(cuf)
      return false unless VALID_MODELS.include?(model)
      return false unless tpemis.match?(/\A[1-9]\z/)
      return false if nnf.to_i.zero?
      return false if %w[55 65].include?(model) && !cnf_ok?(cnf, nnf)

      cdv.to_i == check_digit(digits[0, 43])
    end

    class << self
      alias valid? is_valid
    end

    # Parses a DF-e access key into its fields. For NFCom and NF3e (models 62
    # and 66) `code` has 7 digits and `authorizationSite` comes before it.
    #
    # @param value [String]
    # @return [Hash, nil] `nil` whenever {is_valid} would return false.
    def self.get_info(value)
      return nil unless is_valid(value)

      digits = normalize(value)
      state = StateUtils.get_by_ibge_code(digits[0, 2])

      info = {
        stateCode: state[:code],
        year: 2000 + digits[2, 2].to_i,
        month: digits[4, 2].to_i,
        taxId: digits[6, 14],
        model: digits[20, 2],
        series: digits[22, 3].to_i,
        number: digits[25, 9].to_i,
        emissionType: digits[34, 1].to_i,
        code: digits[35, 8],
        checkDigit: digits[43, 1].to_i
      }
      return info unless AUTHORIZATION_SITE_MODELS.include?(info[:model])

      info.merge(authorizationSite: digits[35, 1].to_i, code: digits[36, 7])
    end
  end
end
