require 'json'
require_relative 'text-utils'

module BrazilianUtils
  # Utilities for looking up Brazil's 27 federative units (states + the
  # Distrito Federal): code (sigla), name, region and IBGE code, sourced
  # from the IBGE Localidades API.
  module StateUtils
    DATA_FILE = File.join(File.dirname(__FILE__), 'data', 'states.json')

    # The 5 regions of Brazil with the code the IBGE gives them.
    REGIONS = [
      { code: 'N', name: 'Norte', ibgeCode: 1 },
      { code: 'NE', name: 'Nordeste', ibgeCode: 2 },
      { code: 'SE', name: 'Sudeste', ibgeCode: 3 },
      { code: 'S', name: 'Sul', ibgeCode: 4 },
      { code: 'CO', name: 'Centro-Oeste', ibgeCode: 5 }
    ].freeze

    # Capital of each state and its IBGE municipality code.
    CAPITALS = {
      'AC' => ['Rio Branco', '1200401'],
      'AL' => ['Maceió', '2704302'],
      'AP' => ['Macapá', '1600303'],
      'AM' => ['Manaus', '1302603'],
      'BA' => ['Salvador', '2927408'],
      'CE' => ['Fortaleza', '2304400'],
      'DF' => ['Brasília', '5300108'],
      'ES' => ['Vitória', '3205309'],
      'GO' => ['Goiânia', '5208707'],
      'MA' => ['São Luís', '2111300'],
      'MT' => ['Cuiabá', '5103403'],
      'MS' => ['Campo Grande', '5002704'],
      'MG' => ['Belo Horizonte', '3106200'],
      'PA' => ['Belém', '1501402'],
      'PB' => ['João Pessoa', '2507507'],
      'PR' => ['Curitiba', '4106902'],
      'PE' => ['Recife', '2611606'],
      'PI' => ['Teresina', '2211001'],
      'RJ' => ['Rio de Janeiro', '3304557'],
      'RN' => ['Natal', '2408102'],
      'RS' => ['Porto Alegre', '4314902'],
      'RO' => ['Porto Velho', '1100205'],
      'RR' => ['Boa Vista', '1400100'],
      'SC' => ['Florianópolis', '4205407'],
      'SP' => ['São Paulo', '3550308'],
      'SE' => ['Aracaju', '2800308'],
      'TO' => ['Palmas', '1721000']
    }.freeze
    private_constant :REGIONS, :CAPITALS

    # @private
    def self.load_data
      @data ||= JSON.parse(File.read(DATA_FILE, encoding: 'UTF-8'))
    end

    private_class_method :load_data

    # @private
    def self.normalize_name(name)
      TextUtils.remove_accents(name.to_s).downcase.strip.gsub(/\s+/, ' ')
    end

    private_class_method :normalize_name

    # @private
    def self.to_symbolized(row)
      {
        code: row['code'].dup,
        name: row['name'].dup,
        regionCode: row['regionCode'].dup,
        regionName: row['regionName'].dup,
        ibgeCode: row['ibgeCode']
      }
    end

    private_class_method :to_symbolized

    # Returns the 27 Brazilian federative units, sorted by name (pt-BR
    # collation, approximated by comparing accent-stripped names).
    #
    # @return [Array<Hash>] Each entry has `:code`, `:name`, `:regionCode`,
    #   `:regionName` and `:ibgeCode`.
    def self.list
      load_data
        .sort_by { |row| normalize_name(row['name']) }
        .map { |row| to_symbolized(row) }
    end

    # Returns the state whose 2-digit IBGE code (cUF) matches `code`.
    #
    # @param code [String, Integer]
    # @return [Hash, nil]
    def self.get_by_ibge_code(code)
      return nil if code.nil?

      # A string may carry the code inside other text, as in "35/SP".
      str = code.is_a?(String) ? code.gsub(/\D/, '') : code.to_s
      return nil unless str.match?(/\A\d+\z/)

      row = load_data.find { |r| r['ibgeCode'] == str.to_i }
      row && to_symbolized(row)
    end

    # Returns the two-letter code (sigla) of a state from its full name.
    #
    # @param name [String]
    # @return [String, nil]
    def self.get_code_by_name(name)
      return nil unless name.is_a?(String)

      normalized = normalize_name(name)
      return nil if normalized.empty?

      row = load_data.find { |r| normalize_name(r['name']) == normalized }
      row && row['code'].dup
    end

    # Returns the full name of a state from its two-letter code (sigla).
    #
    # @param code [String]
    # @return [String, nil]
    def self.get_name_by_code(code)
      return nil unless code.is_a?(String)

      normalized = code.strip.upcase
      return nil if normalized.empty?

      row = load_data.find { |r| r['code'] == normalized }
      row && row['name'].dup
    end

    # Returns the IANA time zone of a state (the zone of its capital).
    #
    # @param state_code [String]
    # @return [String, nil]
    def self.get_timezone(state_code)
      return nil unless state_code.is_a?(String)

      normalized = state_code.strip.upcase
      return nil if normalized.empty?

      row = load_data.find { |r| r['code'] == normalized }
      row && row['timezone'].dup
    end

    # Returns the capital of a state.
    #
    # @param state_code [String] The UF, in any letter case.
    # @return [Hash, nil] `{ code:, name:, stateCode: }`, with the 7-digit IBGE
    #   code of the municipality.
    #
    # @example
    #   StateUtils.get_capital('SP') #=> { code: "3550308", name: "São Paulo", stateCode: "SP" }
    def self.get_capital(state_code)
      return nil unless state_code.is_a?(String)

      uf = state_code.strip.upcase
      name, code = CAPITALS[uf]
      code && { code: code.dup, name: name.dup, stateCode: uf }
    end

    # Lists the 5 regions of Brazil, in the order of their IBGE code.
    #
    # @return [Array<Hash>] `[{ code:, name:, ibgeCode: }]`
    def self.get_regions
      REGIONS.map { |region| region.transform_values(&:dup) }
    end

    # Lists the states of a region, sorted by name.
    #
    # @param region_code [String] `"N"`, `"NE"`, `"SE"`, `"S"` or `"CO"`, in any
    #   letter case.
    # @return [Array<Hash>] In the same shape as {list}; an empty array for an
    #   unknown region.
    def self.list_by_region(region_code)
      return [] unless region_code.is_a?(String)

      normalized = region_code.strip.upcase
      list.select { |state| state[:regionCode] == normalized }
    end
  end
end
