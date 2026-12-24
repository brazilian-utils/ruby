require_relative 'internal'

module BrazilianUtils
  # Utilities for checking the *structure* of a professional council
  # registration number (OAB, CRM, CRO, CRP or CRC). This never validates a
  # check digit — none of these councils publish one — only the digit
  # count and the UF.
  module RegistroProfissionalUtils
    UFS = %w[
      AC AL AP AM BA CE DF ES GO MA MT MS MG PA PB PR PE PI RJ RN RS RO RR SC SP SE TO
    ].freeze

    # Technical categories of the CRO registration (`CRO-SP-TPD 1234`) and the
    # suffixes each one admits; `''` is the dentist. `IS` is the secondary
    # registration and `R` the remitted one.
    CRO_SUFFIXES = {
      '' => %w[IS R],
      'TPD' => %w[IS R],
      'TSB' => %w[IS],
      'ASB' => %w[IS],
      'APD' => %w[IS],
      'CLM' => [],
      'CLF' => [],
      'LPM' => [],
      'LPF' => [],
      'PV' => [],
      'T' => []
    }.freeze
    private_constant :CRO_SUFFIXES

    # Checks the structure of a professional council registration number.
    # Spaces, dots, hyphens and slashes are ignored.
    #
    # @param params [Hash] `:value` (the registration string), `:council`
    #   (`"OAB"`, `"CRM"`, `"CRO"`, `"CRP"` or `"CRC"`) and an optional
    #   `:state` or `:stateCode` (the expected UF).
    # @return [Boolean]
    def self.is_valid(params)
      return false unless params.is_a?(Hash)

      value = params[:value] || params['value']
      council = Internal.option(params, :council)
      expected_state = params[:state] || params['state'] || params[:stateCode] || params['stateCode']

      return false unless value.is_a?(String) && value.match?(%r{\A[0-9A-Za-z\s.\-/]+\z})

      registration = value.gsub(/[^0-9A-Za-z]/, '').upcase
      case council
      when 'OAB', 'CRM'
        valid_oab_crm?(registration, expected_state)
      when 'CRO'
        valid_cro?(registration, expected_state)
      when 'CRP'
        valid_crp?(registration)
      when 'CRC'
        valid_crc?(registration, expected_state)
      else
        false
      end
    end

    class << self
      alias valid? is_valid
    end

    # @private
    def self.valid_uf?(uf, expected_state)
      expected = expected_state.to_s.strip.upcase
      UFS.include?(uf) && (expected.empty? || expected == uf)
    end

    private_class_method :valid_uf?

    # OAB and CRM: 4 to 6 digits plus the UF (`123456/SP`, `123456-SP`).
    #
    # @private
    def self.valid_oab_crm?(registration, expected_state)
      m = registration.match(/\A\d{4,6}([A-Z]{2})\z/)
      !m.nil? && valid_uf?(m[1], expected_state)
    end

    private_class_method :valid_oab_crm?

    # CRO: 3 to 6 digits plus the UF (`12345-SP`), or the council prefix with
    # an optional category and suffix (`CRO-SP-TPD 1234-IS`).
    #
    # @private
    def self.valid_cro?(registration, expected_state)
      m = registration.match(/\A\d{3,6}([A-Z]{2})\z/)
      return valid_uf?(m[1], expected_state) if m

      m = registration.match(/\ACRO([A-Z]{2})([A-Z]{1,3})?\d{3,6}(IS|R)?\z/)
      return false unless m

      suffixes = CRO_SUFFIXES[m[2].to_s]
      return false if suffixes.nil? || (m[3] && !suffixes.include?(m[3]))

      valid_uf?(m[1], expected_state)
    end

    private_class_method :valid_cro?

    # CRP: a 2-digit regional code (01-24) plus 4 to 6 digits
    # (`06/12345`); the expected state is ignored.
    #
    # @private
    def self.valid_crp?(registration)
      m = registration.match(/\A(\d{2})\d{4,6}\z/)
      !m.nil? && m[1].to_i.between?(1, 24)
    end

    private_class_method :valid_crp?

    # CRC: UF, 6 digits, registration type (`O` or `P`) and a digit
    # (`SP-123456/O-3`), optionally a transfer suffix (`T-MG` or `S-MG`).
    #
    # @private
    def self.valid_crc?(registration, expected_state)
      m = registration.match(/\A([A-Z]{2})\d{6}[OP]\d(?:[TS]([A-Z]{2}))?\z/)
      return false if m.nil? || (m[2] && !UFS.include?(m[2]))

      valid_uf?(m[1], expected_state)
    end

    private_class_method :valid_crc?
  end
end
