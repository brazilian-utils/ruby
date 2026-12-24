# frozen_string_literal: true

require_relative '../datasets'

module Datasets
  # Banks with a COMPE code, from the STR participants of the Banco Central.
  # @see https://www.bcb.gov.br/estabilidadefinanceira/participantesstr
  module Banks
    URL = 'https://www.bcb.gov.br/content/estabilidadefinanceira/str1/ParticipantesSTR.csv'
    HEADER = /ISPB.*N[uú]mero_C[oó]digo.*Nome_Extenso/i.freeze
    MINIMUM = 400

    module_function

    # @return [Hash] COMPE code => { 'code', 'ispb', 'name' }
    def parse(csv)
      header, *rows = Datasets.parse_csv(csv, ',')
      raise 'The header of the STR participants changed' unless HEADER.match?(header.to_a.join(','))

      rows.each_with_object({}) do |row, banks|
        ispb, _, code, _, _, name = row
        next unless code.to_s.match?(/\A\d{1,3}\z/) && code.to_i.positive? && !name.to_s.strip.empty?
        raise "#{ispb} is not an ISPB" unless ispb.match?(/\A[0-9A-Z]{8}\z/)

        code = code.rjust(3, '0')
        banks[code] = { 'code' => code, 'ispb' => ispb, 'name' => name.strip }
      end
    end

    def render(banks, current)
      Datasets.pretty(Datasets.merge('banks.json', current.to_h { |bank| [bank['code'], bank] }, banks).values)
    end
  end

  run(__FILE__) do
    banks = Banks.parse(source(Banks::URL).force_encoding('UTF-8'))
    write('banks.json', Banks.render(ensure_complete('STR participants', banks, Banks::MINIMUM), read('banks.json')))
  end
end
