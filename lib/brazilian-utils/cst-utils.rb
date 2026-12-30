require 'json'
require_relative 'internal'

module BrazilianUtils
  # Utilities for the CST (Código de Situação Tributária) tables: ICMS
  # (Tabela A "origem" + Tabela B "tributação"), IPI and PIS/COFINS (which
  # share a table).
  module CSTUtils
    DATA_FILE = File.join(File.dirname(__FILE__), 'data', 'cst.json')
    FORMAT = /\A(?:\d{2}|\d#{Internal::SEPARATORS}\d{2})\z/.freeze
    private_constant :FORMAT

    # @private
    def self.load_data
      @data ||= JSON.parse(File.read(DATA_FILE, encoding: 'UTF-8'))
    end

    private_class_method :load_data

    # @private
    def self.icms_origins
      load_data['icmsOrigin']['entries'].map { |e| e['code'] }
    end

    # @private
    def self.icms_csts
      load_data['icmsCst']['entries'].map { |e| e['code'] }
    end

    # @private
    def self.ipi_csts
      load_data['ipiCst']['entries'].map { |e| e['code'] }
    end

    # @private
    def self.pis_cofins_csts
      load_data['pisCofinsCst']['entries'].map { |e| e['code'] }
    end

    private_class_method :icms_origins, :icms_csts, :ipi_csts, :pis_cofins_csts

    # Checks whether a CST code is valid for a tax.
    #
    # @param value [String, Integer] The 3-digit ICMS form (origin + Tabela B
    #   code) may have separators right after the origin digit (e.g. `"1-10"`).
    #   A single digit is padded to it; 2 digits are read as a Tabela B, IPI or
    #   PIS/COFINS code.
    # @param options [Hash] `:tax` picks the table: `"icms"`, `"ipi"`,
    #   `"pis"` or `"cofins"` (PIS and COFINS share a table). Omitted or
    #   unknown, every table is accepted.
    # @return [Boolean]
    def self.is_valid(value, options = {})
      return false unless Internal.code?(value)

      code = Internal.trim(value)
      code = code.rjust(3, '0') if code.match?(/\A\d\z/)
      return false unless FORMAT.match?(code)

      digits = Internal.digits(code)
      case Internal.option(options, :tax).to_s
      when 'icms' then icms?(digits)
      when 'ipi' then ipi_csts.include?(digits)
      when 'pis', 'cofins' then pis_cofins_csts.include?(digits)
      else icms?(digits) || ipi_csts.include?(digits) || pis_cofins_csts.include?(digits)
      end
    end

    class << self
      alias valid? is_valid
    end

    # The Tabela B code alone, or after the digit of the origin.
    #
    # @private
    def self.icms?(digits)
      return icms_csts.include?(digits) if digits.length == 2

      icms_origins.include?(digits[0]) && icms_csts.include?(digits[1, 2])
    end

    private_class_method :icms?
  end
end
