# frozen_string_literal: true

require 'date'
require_relative '../datasets'

module Datasets
  # Annexes I (segments) and II to XXVI (goods) of the Convênio ICMS 142/18, of
  # the CONFAZ. The page keeps the former wordings next to the ones in force.
  # @see https://www.confaz.fazenda.gov.br/legislacao/convenios/2018/CV142_18
  module CEST
    URL = 'https://www.confaz.fazenda.gov.br/legislacao/convenios/2018/CV142_18'
    HEADING = %r{<p class="A6-1Subtitulo"[^>]*>\s*ANEXO ([IVX]+)\s*</p>}.freeze
    GOODS = %w[
      II III IV V VI VII VIII IX X XI XII XIII XIV XV XVI XVII XVIII XIX XX XXI XXII XXIII XXIV XXV XXVI
    ].freeze
    EFFECTIVE_FROM = /efeitos(?: a partir)?(?: de)? (1[º°o]|\d{2})\.(\d{2})\.(\d{2})\b/.freeze
    MINIMUM = 1000

    module_function

    # @return [Hash] { 'segments' => { code => name }, 'codes' => { code => description } }
    def parse(html, today = Date.today)
      annexes = split_annexes(html)
      missing = ['I', *GOODS] - annexes.keys
      raise "The CEST page lost the annexes #{missing.join(', ')}" if missing.any?

      annexes.each { |numeral, annex| check_amendments(numeral, annex, today) }
      segments = parse_segments(annexes['I'])
      codes = GOODS.each_with_object({}) { |numeral, all| add_goods(numeral, annexes[numeral], segments, all) }
      { 'segments' => segments.sort.to_h, 'codes' => codes.sort.to_h }
    end

    def split_annexes(html)
      parts = html.split(HEADING)
      parts.drop(1).each_slice(2).to_h.slice('I', *GOODS)
    end

    # A wording that is published but not in force yet needs a person.
    def check_amendments(numeral, html, today)
      text(html).scan(EFFECTIVE_FROM) do |day, month, year|
        next unless Date.new(2000 + year.to_i, month.to_i, day.to_i) > today

        raise "Annex #{numeral} has a change that only takes effect on #{day}.#{month}.#{year}: review it first"
      end
    end

    def parse_segments(html)
      rows_in_force(html) { |cells| cells.length == 3 && cells[2].match?(/\A\d{2}\z/) }
        .each_with_object({}) do |(_, name, code), segments|
          raise "The segment #{code} is in force twice" if segments.key?(code)

          segments[code] = name
        end
    end

    def add_goods(numeral, html, segments, codes)
      rows = rows_in_force(html) { |cells| cells[1].to_s.match?(/\A\d{2}\.\d{3}\.\d{2}\z/) }
      rows = rows.reject { |cells| cells[3].nil? || cells[3].upcase.start_with?('REVOGADO') }
      rows.each do |_, cest, _, description|
        code = cest.delete('.')
        unless segments.key?(code[0, 2]) && code[0, 2] == rows.first[1][0, 2]
          raise "The CEST #{cest} is not of the segment of the annex #{numeral}"
        end
        raise "The CEST #{cest} is empty or in force twice" if description.empty? || codes.key?(code)

        codes[code] = description.sub(/[.;\s]+\z/, '')
      end
    end

    # The rows the block accepts, without the former wordings: they are green,
    # or come after a note that says so.
    def rows_in_force(html)
      former = false
      html.scan(%r{<tr[^>]*>(.*?)</tr>}m).each_with_object([]) do |(row, *), rows|
        cells = row.scan(%r{<td[^>]*>(.*?)</td>}m).map { |cell,| text(cell) }
        if yield(cells)
          rows << cells unless former || row.match?(/class="[^"]*verde/)
          former = false
        else
          former = row.match?(/class="[^"]*Remiss/) && cells.first.to_s.match?(/\ARedação (?:anterior|original)/)
        end
      end
    end

    def text(html)
      Datasets.squish(Datasets.decode_entities(html.gsub(/<!--.*?-->/m, '').gsub(/<[^>]+>/, '')))
    end
  end

  run(__FILE__) do
    table = CEST.parse(source(CEST::URL).force_encoding('UTF-8'))
    ensure_complete('CEST', table['codes'], CEST::MINIMUM)
    write('cest.json', pretty(table))
  end
end
