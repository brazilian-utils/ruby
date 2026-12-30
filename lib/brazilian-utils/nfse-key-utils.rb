require_relative 'cnpj-utils'
require_relative 'cpf-utils'
require_relative 'state-utils'

module BrazilianUtils
  # Utilities for the access key (chave de acesso) of the national NFS-e, the
  # electronic service invoice: 50 positions, numeric but for an alphanumeric
  # CNPJ.
  module NfseKeyUtils
    LENGTH = 50

    # Fields of the key, in order: municipality, generator environment, type
    # of tax ID, tax ID, number of the NFS-e, year and month, random code and
    # check digit.
    FIELDS_REGEX = %r{
      \A(?:nfs)?(\d{7})[\s.\-/]*(\d)[\s.\-/]*(\d)[\s.\-/]*([\dA-Z]{14})[\s.\-/]*
      (\d{13})[\s.\-/]*(\d{4})[\s.\-/]*(\d{9})[\s.\-/]*(\d)\z
    }xi.freeze
    private_constant :FIELDS_REGEX

    # Largest integer read as a code (2**53 - 1), the limit every
    # Brazilian Utils library shares; a larger one is never a code.
    MAX_INTEGER = 9_007_199_254_740_991
    private_constant :MAX_INTEGER

    # Modulus 11 with weights 2 to 9 from right to left; a letter is worth its
    # ASCII code minus 48.
    #
    # @private
    def self.check_digit(base)
      sum = base.reverse.each_char.with_index.sum { |char, i| (char.ord - 48) * (2 + i % 8) }
      remainder = sum % 11
      remainder < 2 ? 0 : 11 - remainder
    end

    private_class_method :check_digit

    # Type and digits of the tax ID; nil when it is invalid. A CPF comes with
    # 3 zeros on the left.
    #
    # @private
    def self.read_tax_id(type, field)
      case type
      when '1' then ['cpf', field[3, 11]] if field.start_with?('000') && CPFUtils.valid?(field[3, 11])
      when '2' then ['cnpj', field] if CNPJUtils.valid?(field, version: field.match?(/[A-Z]/) ? 2 : 1)
      end
    end

    private_class_method :read_tax_id

    # Checks whether a value is a valid NFS-e access key: state, generator
    # environment, tax ID, number, month and check digit. The `NFS` prefix of
    # the XML `Id` and separators between the fields are accepted.
    #
    # @param value [String]
    # @return [Boolean]
    def self.is_valid(value)
      !get_info(value).nil?
    end

    class << self
      alias valid? is_valid
    end

    # Reads the fields of an NFS-e access key.
    #
    # @param value [String]
    # @return [Hash, nil] `{ municipalityCode:, stateCode:, generatorEnvironment:,
    #   taxIdType:, taxId:, number:, year:, month:, code:, checkDigit: }`, nil if
    #   the key is invalid.
    def self.get_info(value)
      return nil unless value.is_a?(String)

      match = value.strip.match(FIELDS_REGEX)
      return nil unless match

      municipality, environment, type, field, number, period, code, digit = match.captures.map(&:upcase)
      state = StateUtils.get_by_ibge_code(municipality[0, 2])
      month = period[2, 2].to_i
      return nil unless state && %w[1 2].include?(environment) && month.between?(1, 12) && number.to_i.positive?
      return nil unless check_digit(match.captures[0..-2].join.upcase) == digit.to_i

      tax_id_type, tax_id = read_tax_id(type, field)
      return nil unless tax_id_type

      {
        municipalityCode: municipality,
        stateCode: state[:code],
        generatorEnvironment: environment.to_i,
        taxIdType: tax_id_type,
        taxId: tax_id,
        number: number.to_i,
        year: 2000 + period[0, 2].to_i,
        month: month,
        code: code,
        checkDigit: digit.to_i
      }
    end

    # Removes the formatting and the `NFS` prefix of a key and returns up to 50
    # letters and digits, in upper case.
    #
    # @param value [String, Numeric]
    # @return [String]
    def self.parse(value)
      return '' unless value.is_a?(String) || (value.is_a?(Integer) && value.between?(0, MAX_INTEGER))

      value.to_s.gsub(/[^0-9A-Za-z]/, '').upcase.sub(/\A[A-Z]+/, '')[0, LENGTH]
    end
  end
end
