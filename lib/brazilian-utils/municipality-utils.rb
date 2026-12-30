require 'json'
require_relative 'area-code-utils'
require_relative 'text-utils'
require_relative 'internal'
require_relative 'state-utils'

module BrazilianUtils
  # Utilities for looking up Brazilian municipalities by IBGE code, sourced
  # from the IBGE Localidades API (5,571 municipalities).
  module MunicipalityUtils
    DATA_FILE = File.join(File.dirname(__FILE__), 'data', 'municipalities.json')

    # @private
    def self.load_data
      @data ||= JSON.parse(File.read(DATA_FILE, encoding: 'UTF-8'))
    end

    private_class_method :load_data

    # @private
    def self.to_symbolized(row)
      { code: row['code'].dup, name: row['name'].dup, stateCode: row['stateCode'].dup }
    end

    private_class_method :to_symbolized

    # Looks a municipality up by its 7-digit IBGE code.
    #
    # @param code [String, Integer]
    # @return [Hash, nil]
    def self.get_by_code(code)
      str = Internal.digits(code)
      return nil unless str.length == 7

      row = load_data.find { |r| r['code'] == str }
      row && to_symbolized(row)
    end

    # Returns Brazilian municipalities, sorted by name (pt-BR collation) and,
    # for the same name, by the name of the state.
    #
    # @param state_code [String, nil] Only that state's municipalities; when
    #   omitted, every municipality. An empty or unknown code returns an
    #   empty list. Letter case and spaces around it are ignored.
    # @return [Array<Hash>]
    def self.list(state_code = nil)
      rows = load_data

      unless state_code.nil?
        return [] unless state_code.is_a?(String)

        state_code = Internal.trim(state_code).upcase
        rows = rows.select { |r| r['stateCode'] == state_code }
      end

      rows
        .sort_by { |r| [collation_key(r['name']), r['name'], state_order[r['stateCode']]] }
        .map { |r| to_symbolized(r) }
    end

    # Finds the IBGE code of a municipality by its name and state. Accents,
    # letter case, repeated spaces and the kind of apostrophe are ignored.
    #
    # @param params [Hash] `:municipalityName` (String) and `:stateCode`
    #   (String, the UF).
    # @return [String, nil] The 7-digit IBGE code, nil when the state has no
    #   municipality with that name.
    #
    # @example
    #   MunicipalityUtils.get_code_by_name(municipalityName: 'sao paulo', stateCode: 'SP') #=> "3550308"
    def self.get_code_by_name(params)
      return nil unless params.is_a?(Hash)

      name = params[:municipalityName] || params['municipalityName']
      state_code = params[:stateCode] || params['stateCode']
      return nil unless name.is_a?(String) && state_code.is_a?(String)

      code_index[[state_code.strip.upcase, normalize_name(name)]]&.dup
    end

    # Lists the municipalities of an area code (DDD), by state and name.
    #
    # @param area_code [String, Numeric]
    # @return [Array<Hash>] In the same shape as {get_by_code}; an empty array
    #   for an unknown area code.
    #
    # @example
    #   MunicipalityUtils.list_by_area_code(61).first #=> { code: "5300108", name: "Brasília", stateCode: "DF" }
    def self.list_by_area_code(area_code)
      info = AreaCodeUtils.get_info(area_code)
      return [] unless info

      rows = area_code_index.fetch(info[:areaCode], []).group_by { |row| row['stateCode'] }
      info[:stateCodes].flat_map { |state_code| rows.fetch(state_code, []).map { |row| to_symbolized(row) } }
    end

    # What people and word processors write in place of an apostrophe, as in
    # "Olho d’Água". The acute accent is the character of its own, not a mark.
    APOSTROPHES = /[’‘´`]/.freeze
    private_constant :APOSTROPHES

    # @private
    def self.normalize_name(name)
      TextUtils.remove_accents(name).gsub(APOSTROPHES, "'").gsub(/\s+/, ' ').strip.upcase
    end

    # Accents and letter case do not count; a space comes before a hyphen, which
    # comes before an apostrophe, and all of them before the letters.
    #
    # @private
    def self.collation_key(name)
      TextUtils.remove_accents(name).downcase.tr(" \\-'’", "\x01\x02\x03\x03")
    end

    # @private
    def self.state_order
      @state_order ||= StateUtils.list.each_with_index.to_h { |state, index| [state[:code], index] }
    end

    # Codes by state and normalized name; the first municipality listed wins.
    #
    # @private
    def self.code_index
      @code_index ||= load_data.each_with_object({}) do |row, index|
        index[[row['stateCode'], normalize_name(row['name'])]] ||= row['code']
      end
    end

    # The rows of each DDD, in the order of the table.
    #
    # @private
    def self.area_code_index
      @area_code_index ||= load_data.group_by { |row| AreaCodeUtils.get_by_municipality_code(row['code']) }
    end

    private_class_method :collation_key, :state_order, :normalize_name, :code_index, :area_code_index
  end
end
