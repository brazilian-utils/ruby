# frozen_string_literal: true

require_relative '../datasets'

module Datasets
  # Nomenclatura Brasileira de Serviços 2.0, published by the MDIC.
  module NBS
    URL = 'https://www.gov.br/mdic/pt-br/images/REPOSITORIO/scs/decos/NBS/NBSa_2-0.csv'
    HEADER = ['NBS 2.0', 'DESCRIÇÃO'].freeze
    MINIMUM = 900

    module_function

    # @return [Hash] code => description, only of the codes with 9 digits
    def parse(csv)
      header, *rows = Datasets.parse_csv(csv, ';').map { |row| row.map { |field| Datasets.squish(field) } }
      raise "The header of the NBS is not #{HEADER.join(';')}" unless header&.first(2) == HEADER

      rows.each_with_object({}) do |(code, description), codes|
        next if description.to_s.empty? || !code.match?(/\A\d\.\d{4}\.\d{2}\.\d{2}\z/)

        codes[code.delete('.')] = description
      end.sort.to_h
    end
  end

  run(__FILE__) do
    codes = NBS.parse(source(NBS::URL).force_encoding('ISO-8859-1').encode('UTF-8'))
    write('nbs.json', pretty(ensure_complete('NBS', codes, NBS::MINIMUM)))
  end
end
