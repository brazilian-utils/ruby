# frozen_string_literal: true

require_relative '../datasets'

module Datasets
  # Tabela de Natureza Jurídica 2021 of the CONCLA/IBGE, a PDF. The retired
  # codes are not in it: they are kept by hand in legal_nature.json, from the
  # correspondence tables between the versions.
  # @see https://concla.ibge.gov.br/estrutura/natjur-estrutura/natureza-juridica-2021
  # @see https://concla.ibge.gov.br/classificacoes/correspondencias/natureza-juridica.html
  module LegalNature
    URL = 'https://concla.ibge.gov.br/images/concla/documentacao/CONCLA-TNJ2021-EstruturaDetalhada.pdf'
    EXPECTED = 92
    TYPOS = { 'Frente Plebiscitária ou Referendaria' => 'Frente Plebiscitária ou Referendária' }.freeze
    STRING = /\(((?:[^()\\]|\\.)*)\)/m.freeze
    ESCAPES = { 'n' => "\n", 'r' => "\r", 't' => "\t" }.freeze

    module_function

    # @return [Hash] code => description
    def parse(lines)
      lines.each_with_object({}) do |line, codes|
        match = /\A\s*(\d{3})-(\d)\s*-\s*(.+?)\s*\z/.match(line) or next
        description = Datasets.squish(match[3])
        codes[match[1] + match[2]] = TYPOS.fetch(description, description)
      end
    end

    # Text lines of the PDF, from the top of each page to its bottom.
    def extract_lines(pdf)
      inflate_streams(pdf).flat_map do |stream|
        blocks = stream.scan(/BT(.*?)ET/m).filter_map do |body,|
          x, y = body.scan(/([-\d.]+)\s+([-\d.]+)\s+Tm/).last
          text = block_text(body)
          [y.to_f.round(1), x.to_f, text] unless x.nil? || text.empty?
        end
        blocks.group_by(&:first).sort_by { |y, _| -y }.map { |_, row| row.sort_by { |block| block[1] }.map(&:last).join }
      end
    end

    def inflate_streams(pdf)
      pdf.b.scan(/stream\r?\n?(.*?)endstream/mn).filter_map do |content,|
        Zlib::Inflate.new.inflate(content).force_encoding('ISO-8859-1').encode('UTF-8')
      rescue Zlib::Error
        nil
      end
    end

    def block_text(body)
      arrays = body.scan(/\[((?:[^\[\]\\]|\\.)*)\]\s*TJ/m).map { |array,| array.scan(STRING).join }
      strings = body.scan(/#{STRING}\s*Tj/m).map(&:first)
      (arrays + strings).join.gsub(/\\(?:([0-7]{1,3})|(.))/m) do
        octal, char = Regexp.last_match.captures
        octal ? octal.oct.chr('ISO-8859-1').encode('UTF-8') : ESCAPES.fetch(char, char)
      end
    end

    def render(codes, current)
      gone = current['inForce'].map { |nature| nature['code'] } - codes.keys
      raise "Move the codes #{gone.join(' ')} to \"retired\" by hand" if gone.any?

      categories = current.values.flatten.to_h { |nature| [nature['code'][0], nature['category']] }
      in_force = codes.sort.map do |code, description|
        { 'code' => code, 'description' => description, 'category' => categories.fetch(code[0]), 'legacy' => false }
      end
      retired = current['retired'].reject { |nature| codes.key?(nature['code']) }
      Datasets.pretty({ 'inForce' => in_force, 'retired' => retired }, indent: '  ')
    end
  end

  run(__FILE__) do
    codes = LegalNature.parse(LegalNature.extract_lines(source(LegalNature::URL)))
    raise "Expected #{LegalNature::EXPECTED} legal natures, got #{codes.length}" unless codes.length == LegalNature::EXPECTED

    write('legal_nature.json', LegalNature.render(codes, read('legal_nature.json')))
  end
end
