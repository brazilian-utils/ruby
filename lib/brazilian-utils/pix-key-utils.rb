require_relative 'cpf-utils'
require_relative 'cnpj-utils'
require_relative 'phone-utils'
require_relative 'internal'

module BrazilianUtils
  # Utilities for identifying and validating a Pix key (DICT key formats):
  # a CPF, a CNPJ, an email, a Brazilian mobile phone or a random EVP key.
  module PixKeyUtils
    UUID_REGEX = /\A[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\z/i.freeze
    EMAIL_REGEX = /
      \A
      [a-z0-9.!\#$'*+\/=?^_`{|}~-]+
      @
      [a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?
      (?:\.[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?)*
      \z
    /x.freeze

    # What a phone is written with.
    PHONE_REGEX = /\A[\d ()+.-]+\z/.freeze
    private_constant :PHONE_REGEX

    MAX_EMAIL_LENGTH = 77

    # Identifies a Pix key and normalizes it to the canonical form the
    # DICT expects inside a BR Code. The 11 digits that are both a valid CPF and
    # a valid phone are a CPF, unless written with the country code.
    #
    # @param value [String]
    # @return [Hash, nil] `{ type:, value: }`, or nil when `value` is not a
    #   valid Pix key.
    def self.get_info(value)
      return nil unless value.is_a?(String)

      str = Internal.trim(value)
      return { type: 'evp', value: str.downcase } if UUID_REGEX.match?(str)

      if str.include?('@')
        email = str.downcase
        return EMAIL_REGEX.match?(email) && email.length <= MAX_EMAIL_LENGTH ? { type: 'email', value: email } : nil
      end

      return { type: 'cnpj', value: CNPJUtils.parse(str, version: 2) } if CNPJUtils.valid?(str, version: 2)
      return { type: 'cpf', value: Internal.digits(str) } if CPFUtils.valid?(str)
      return nil unless PHONE_REGEX.match?(str) && PhoneUtils.is_valid_mobile(str)

      { type: 'phone', value: "+55#{PhoneUtils.parse(str)}" }
    end

    # Checks whether a value is a valid Pix key.
    #
    # @param value [String]
    # @param options [Hash] `:accept` (or `:types`) restricts the accepted key types
    #   (`%w[cpf cnpj email phone evp]`); an empty list rejects everything.
    # @return [Boolean]
    def self.is_valid(value, options = {})
      info = get_info(value)
      return false unless info

      types = Internal.option(options, :accept) || Internal.option(options, :types)
      types.is_a?(Array) ? types.map(&:to_s).include?(info[:type]) : true
    end

    class << self
      alias valid? is_valid
    end
  end
end
