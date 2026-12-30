# frozen_string_literal: true

require_relative '../datasets'

module Datasets
  # Municipalities, from the localities API of the IBGE.
  # @see https://servicodados.ibge.gov.br/api/docs/localidades
  module Municipalities
    URL = 'https://servicodados.ibge.gov.br/api/v1/localidades/municipios'
    MINIMUM = 5570

    module_function

    # @return [Array<Hash>] { 'code', 'name', 'stateCode' }, by name
    def parse(json)
      rows = JSON.parse(json).map do |city|
        code = city['id'].to_s
        state = state_code(city)
        unless code.match?(/\A\d{7}\z/) && state.to_s.match?(/\A[A-Z]{2}\z/) && !city['nome'].to_s.strip.empty?
          raise "The IBGE has an unexpected municipality: #{city.inspect[0, 200]}"
        end

        { 'code' => code, 'name' => Datasets.squish(city['nome']), 'stateCode' => state }
      end
      raise 'The IBGE repeats a municipality' if rows.uniq { |row| row['code'] }.length < rows.length

      rows.sort_by.with_index { |row, index| [collation_key(row['name']), index] }
    end

    # The newest municipalities have no microregion.
    def state_code(city)
      city.dig('microrregiao', 'mesorregiao', 'UF', 'sigla') ||
        city.dig('regiao-imediata', 'regiao-intermediaria', 'UF', 'sigla')
    end

    def collation_key(name)
      name.unicode_normalize(:nfd).gsub(/\p{M}/, '').downcase
    end

    def render(rows)
      "[#{rows.map { |row| Datasets.single_line(row) }.join(', ')}]"
    end
  end

  run(__FILE__) do
    rows = Municipalities.parse(source(Municipalities::URL).force_encoding('UTF-8'))
    ensure_complete('Municipalities', rows, Municipalities::MINIMUM)
    write('municipalities.json', Municipalities.render(rows))
  end
end
