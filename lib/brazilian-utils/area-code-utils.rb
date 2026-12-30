require 'json'

module BrazilianUtils
  # Utilities for looking up Brazilian area codes (DDD), sourced from the
  # Anatel Plano Geral de Numeração.
  module AreaCodeUtils
    DATA_FILE = File.join(File.dirname(__FILE__), 'data', 'area_codes.json')
    MUNICIPALITIES_FILE = File.join(File.dirname(__FILE__), 'data', 'municipality_area_codes.json')

    # @private
    def self.load_data
      @data ||= JSON.parse(File.read(DATA_FILE, encoding: 'UTF-8'))
    end

    private_class_method :load_data

    # @private
    def self.to_symbolized(row)
      {
        areaCode: row['areaCode'],
        stateCode: row['stateCode'].dup,
        stateName: row['stateName'].dup,
        regionCode: row['regionCode'].dup,
        regionName: row['regionName'].dup,
        stateCodes: row['stateCodes'].map(&:dup)
      }
    end

    private_class_method :to_symbolized

    # Returns the state and region a DDD (area code) belongs to.
    #
    # @param area_code [String, Integer]
    # @return [Hash, nil]
    def self.get_info(area_code)
      return nil if area_code.nil?

      # A string may carry the code inside other text, as in "(0xx11)".
      str = area_code.is_a?(String) ? area_code.gsub(/\D/, '') : area_code.to_s
      return nil unless str.match?(/\A\d+\z/)

      row = load_data.find { |r| r['areaCode'] == str.to_i }
      row && to_symbolized(row)
    end

    # Returns every DDD that serves a state, sorted ascending.
    #
    # @param state_code [String]
    # @return [Array<Integer>]
    def self.list_by_state(state_code)
      return [] unless state_code.is_a?(String)

      normalized = state_code.strip.upcase
      return [] if normalized.empty?

      load_data
        .select { |r| r['stateCodes'].include?(normalized) }
        .map { |r| r['areaCode'] }
        .sort
    end

    # Returns the area code (DDD) of a municipality, from the Anatel table of
    # municipalities by area code.
    #
    # @param code [String, Numeric] The 7-digit IBGE municipality code.
    # @return [Integer, nil]
    #
    # @example
    #   AreaCodeUtils.get_by_municipality_code('3550308') #=> 11
    def self.get_by_municipality_code(code)
      return nil unless code.is_a?(String) || (code.is_a?(Integer) && !code.negative?)

      municipality_area_codes[code.to_s.gsub(/\D/, '')]
    end

    # @private
    def self.municipality_area_codes
      @municipality_area_codes ||= JSON.parse(File.read(MUNICIPALITIES_FILE, encoding: 'UTF-8'))
    end

    private_class_method :municipality_area_codes
  end
end
