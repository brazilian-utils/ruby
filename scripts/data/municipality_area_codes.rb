# frozen_string_literal: true

require_relative '../datasets'

module Datasets
  # Area code (DDD) of each municipality, from the Plano Geral de Códigos
  # Nacionais, in the open data of the Anatel.
  # @see https://www.anatel.gov.br/dadosabertos/paineis_de_dados/areastarifarias/pgcn.zip
  module MunicipalityAreaCodes
    URL = 'https://www.anatel.gov.br/dadosabertos/paineis_de_dados/areastarifarias/pgcn.zip'
    FILE = 'pgcn/Codigos_Nacionais.csv'
    HEADER = %w[
      CO_MUNICIPIO SG_UF NO_UF NO_MUNICIPIO CN DT_INICIO_VIGENCIA DT_FIM_VIGENCIA DE_ALTERACAO_REGULAMENTAR VIGENTE
    ].freeze
    MINIMUM = 5570

    module_function

    # @return [Hash] IBGE code of the municipality => area code
    def parse(csv)
      header, *rows = Datasets.parse_csv(csv, ';')
      raise "The header of #{FILE} is not #{HEADER.join(';')}" unless header == HEADER

      rows.select { |row| row[8] == 'Sim' }.each_with_object({}) do |row, codes|
        code, _, _, _, area_code = row
        unless code.match?(/\A\d{7}\z/) && area_code.match?(/\A[1-9]{2}\z/)
          raise "#{FILE} has an unexpected row: #{row.join(';')}"
        end
        raise "The municipality #{code} has two area codes in force" if codes.key?(code)

        codes[code] = area_code.to_i
      end.sort.to_h
    end
  end

  run(__FILE__) do
    csv = unzip(source(MunicipalityAreaCodes::URL)).fetch(MunicipalityAreaCodes::FILE).dup.force_encoding('UTF-8')
    codes = ensure_complete('Area codes', MunicipalityAreaCodes.parse(csv), MunicipalityAreaCodes::MINIMUM)
    write('municipality_area_codes.json', single_line(codes))
  end
end
